import test from 'node:test';
import assert from 'node:assert/strict';
import {
  DEFAULT_MACHINE_STATE,
  DEFAULT_PROVISIONED_PACKAGES,
  DEFAULT_USER_PACKAGES,
  compareWindowsVersions,
  decodeSysprepLog,
  evaluateAppxParity,
  evaluatePreflightGates,
  inspectScriptContent,
} from './sysprepEngine';

test('compareWindowsVersions handles 4-part Windows version strings accurately', () => {
  assert.equal(compareWindowsVersions('11.2405.2.0', '11.2405.2.0'), 0);
  assert.equal(compareWindowsVersions('11.2406.0.0', '11.2405.99.0'), 1);
  assert.equal(compareWindowsVersions('1.20.11781.0', '1.21.100.0'), -1);
});

test('evaluateAppxParity flags higher user versions and unprovisioned packages while ignoring frameworks', () => {
  const packages = [
    ...DEFAULT_USER_PACKAGES,
    {
      id: 'pkg-updated',
      name: 'Microsoft.WindowsCalculator',
      packageFullName: 'Microsoft.WindowsCalculator_11.2501.0.0_x64__8wekyb3d8bbwe',
      version: '11.2501.0.0',
      signatureKind: 'Store' as const,
      isFramework: false,
      nonRemovable: false,
      installState: 'Installed' as const,
    },
    {
      id: 'pkg-extra',
      name: 'Contoso.UserOnlyApp',
      packageFullName: 'Contoso.UserOnlyApp_2.0.0.0_x64__abc123',
      version: '2.0.0.0',
      signatureKind: 'Store' as const,
      isFramework: false,
      nonRemovable: false,
      installState: 'Installed' as const,
    },
  ];

  const win11Mismatches = evaluateAppxParity(packages, DEFAULT_PROVISIONED_PACKAGES, 26100);
  assert.equal(win11Mismatches.length, 2);
  assert.equal(win11Mismatches[0].reason, 'version-higher');
  assert.match(win11Mismatches[0].remediationCommand, /-AllUsers/);
  assert.equal(win11Mismatches[1].reason, 'not-provisioned');

  // Windows 10 1803 (Build 17134) does not support Remove-AppxPackage -AllUsers
  const win10OldMismatches = evaluateAppxParity(packages, DEFAULT_PROVISIONED_PACKAGES, 17134);
  assert.equal(win10OldMismatches.length, 2);
  assert.doesNotMatch(win10OldMismatches[0].remediationCommand, /-AllUsers/);
});

test('evaluatePreflightGates passes clean baseline and blocks BitLocker, Entra ID, and Online states', () => {
  const cleanGates = evaluatePreflightGates(DEFAULT_MACHINE_STATE, 'pre-sysprep', []);
  assert.equal(cleanGates.every((g) => g.status === 'PASS'), true);

  const blockedState = {
    ...DEFAULT_MACHINE_STATE,
    azureAdJoined: true,
    bitLockerStatus: 'WaitingForActivation' as const,
    hasRoutedGateway: true,
  };
  const blockedGates = evaluatePreflightGates(blockedState, 'pre-sysprep', []);
  assert.equal(blockedGates.find((g) => g.id === 'network')?.status, 'BLOCK');
  assert.equal(blockedGates.find((g) => g.id === 'audit-state')?.status, 'BLOCK');
  assert.equal(blockedGates.find((g) => g.id === 'bitlocker')?.status, 'BLOCK');
});

test('decodeSysprepLog decodes multiple official HRESULT signatures', () => {
  const sample = [
    '2026-11-29 10:02:11, Error SYSPRP Package Microsoft.BingNews_4.55.0.0 was installed for a user, but not provisioned for all users. Error: 0x80073cf2',
    '2026-11-29 10:02:12, Error SYSPRP BdeSysprep: BitLocker is enabled on volume C:. HRESULT = 0x80310039',
  ].join('\n');

  const decoded = decodeSysprepLog(sample);
  assert.equal(decoded.length, 2);
  assert.equal(decoded[0].code, '0x80073cf2');
  assert.equal(decoded[1].code, '0x80310039');
});

test('inspectScriptContent verifies ASCII CRLF hygiene and detects deprecated APIs', () => {
  const clean = '@echo off\r\nSet-StrictMode -Version 2.0;\r\n';
  const cleanResult = inspectScriptContent(clean);
  assert.equal(cleanResult.isPureAsciiCrlf, true);
  assert.equal(cleanResult.hasStrictMode, true);
  assert.equal(cleanResult.deprecatedHits.length, 0);

  const dirty = '@echo off\nwmic os get caption\n—smartdash\n';
  const dirtyResult = inspectScriptContent(dirty);
  assert.equal(dirtyResult.isPureAsciiCrlf, false);
  assert.equal(dirtyResult.nonAsciiChars, 1);
  assert.deepEqual(dirtyResult.deprecatedHits, ['WMIC']);
});
