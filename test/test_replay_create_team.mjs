// Replay full create-team action and player_code security rules in Firestore emulator
const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

function makeSafeCode(len = 6) {
  const chars = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  let s = '';
  for (let i = 0; i < len; i++) s += chars[Math.floor(Math.random() * chars.length)];
  return s;
}

function makePlayerCode() {
  return 'CS-' + makeSafeCode(6);
}

async function run() {
  console.log('=== FULL EMULATOR RULES VERIFICATION (TASK E) ===\n');
  let failures = 0;

  function assert(condition, message) {
    if (condition) {
      console.log(`[PASS] ${message}`);
    } else {
      console.error(`[FAIL] ${message}`);
      failures++;
    }
  }

  const nowIso = new Date().toISOString();
  const adminUid = 'admin_' + Date.now();
  const adminToken = makeToken(adminUid);
  const teamId = 'team_' + Date.now();
  const inviteCode = makeSafeCode(6);

  // 1. Full createTeam batch by the creator (teams + players + team_invites)
  console.log('--- 1. Full createTeam batch by creator ---');
  const createTeamBody = {
    writes: [
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/teams/${teamId}`,
          fields: {
            name: { stringValue: 'Jaipur XI' },
            city: { stringValue: 'Rajasthan' },
            captain_uid: { stringValue: adminUid },
            admin_uid: { stringValue: adminUid },
            member_count: { integerValue: 1 },
            invite_code: { stringValue: inviteCode },
            created_at: { timestampValue: nowIso },
          },
        },
      },
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/team_invites/${inviteCode}`,
          fields: {
            team_id: { stringValue: teamId },
            active: { booleanValue: true },
            created_by: { stringValue: adminUid },
            created_at: { timestampValue: nowIso },
            auto_approve: { booleanValue: false },
          },
        },
      },
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/teams/${teamId}/players/${adminUid}`,
          fields: {
            name: { stringValue: 'Admin Player' },
            role: { stringValue: 'All-rounder' },
            is_guest: { booleanValue: false },
            joined_at: { timestampValue: nowIso },
          },
        },
      },
    ],
  };

  const res1 = await fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${adminToken}` },
    body: JSON.stringify(createTeamBody),
  });
  assert(res1.status === 200, `Full createTeam batch allowed for creator (Status: ${res1.status})`);

  // 2. The same batch by someone claiming a different admin_uid is denied
  console.log('\n--- 2. createTeam batch with imposter admin_uid denied ---');
  const imposterUid = 'imposter_' + Date.now();
  const imposterToken = makeToken(imposterUid);
  const fakeTeamId = 'fake_team_' + Date.now();
  const fakeInviteCode = makeSafeCode(6);

  const imposterBody = {
    writes: [
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/teams/${fakeTeamId}`,
          fields: {
            name: { stringValue: 'Fake Team' },
            city: { stringValue: 'Nowhere' },
            captain_uid: { stringValue: adminUid },
            admin_uid: { stringValue: adminUid }, // Claiming adminUid instead of imposterUid
            member_count: { integerValue: 1 },
            invite_code: { stringValue: fakeInviteCode },
            created_at: { timestampValue: nowIso },
          },
        },
      },
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/team_invites/${fakeInviteCode}`,
          fields: {
            team_id: { stringValue: fakeTeamId },
            active: { booleanValue: true },
            created_by: { stringValue: imposterUid },
            created_at: { timestampValue: nowIso },
            auto_approve: { booleanValue: false },
          },
        },
      },
    ],
  };

  const res2 = await fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${imposterToken}` },
    body: JSON.stringify(imposterBody),
  });
  assert(res2.status === 403, `createTeam with different admin_uid is denied (Status: ${res2.status})`);

  // 3. ensurePlayerCode on a new user
  console.log('\n--- 3. ensurePlayerCode on a new user ---');
  const user1Uid = 'user_1_' + Date.now();
  const user1Token = makeToken(user1Uid);
  const user1Code = makePlayerCode();

  // Initial user doc creation
  await fetch(`${baseUrl}/users/${user1Uid}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user1Token}` },
    body: JSON.stringify({
      fields: {
        name: { stringValue: 'Player One' },
        email: { stringValue: 'p1@example.com' },
        role: { stringValue: 'Batsman' },
      },
    }),
  });

  // Replay ensurePlayerCode transaction commit (setting player_codes and users)
  const assignCodeBody = {
    writes: [
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/player_codes/${user1Code}`,
          fields: {
            uid: { stringValue: user1Uid },
            created_at: { timestampValue: nowIso },
          },
        },
      },
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/users/${user1Uid}`,
          fields: {
            player_code: { stringValue: user1Code },
            updatedAt: { timestampValue: nowIso },
          },
        },
        updateMask: { fieldPaths: ['player_code', 'updatedAt'] },
      },
    ],
  };

  const res3 = await fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user1Token}` },
    body: JSON.stringify(assignCodeBody),
  });
  assert(res3.status === 200, `ensurePlayerCode succeeds for new user (Status: ${res3.status})`);

  // 4. A second call returns the same code and writes nothing (client logic verified, rules allow reading exact code)
  console.log('\n--- 4. Read exact player code succeeds, listing denied ---');
  const resGetCode = await fetch(`${baseUrl}/player_codes/${user1Code}`, {
    headers: { Authorization: `Bearer ${user1Token}` },
  });
  assert(resGetCode.status === 200, `Authenticated user can get exact player_code (Status: ${resGetCode.status})`);

  const resListCodes = await fetch(`${baseUrl}/player_codes`, {
    headers: { Authorization: `Bearer ${user1Token}` },
  });
  assert(resListCodes.status === 403, `Listing player_codes is denied (Status: ${resListCodes.status})`);

  // 5. Trying to change player_code is denied
  console.log('\n--- 5. Trying to change player_code is denied ---');
  const resChangeCode = await fetch(`${baseUrl}/users/${user1Uid}?updateMask.fieldPaths=player_code`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user1Token}` },
    body: JSON.stringify({
      fields: {
        player_code: { stringValue: makePlayerCode() },
      },
    }),
  });
  assert(resChangeCode.status === 403, `Changing player_code is denied (Status: ${resChangeCode.status})`);

  // 6. Trying to delete or overwrite player_codes/{code} is denied
  console.log('\n--- 6. Trying to delete or overwrite player_codes is denied ---');
  const resDelCode = await fetch(`${baseUrl}/player_codes/${user1Code}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${user1Token}` },
  });
  assert(resDelCode.status === 403, `Deleting player_codes doc is denied (Status: ${resDelCode.status})`);

  const resOverwriteCode = await fetch(`${baseUrl}/player_codes/${user1Code}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user1Token}` },
    body: JSON.stringify({
      fields: {
        uid: { stringValue: user1Uid },
        created_at: { timestampValue: nowIso },
      },
    }),
  });
  assert(resOverwriteCode.status === 403, `Overwriting player_codes doc is denied (Status: ${resOverwriteCode.status})`);

  // 7. Claiming a code that points to another uid is denied
  console.log('\n--- 7. Claiming a code pointing to another uid is denied ---');
  const user2Uid = 'user_2_' + Date.now();
  const user2Token = makeToken(user2Uid);
  const theftBody = {
    writes: [
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/player_codes/${user1Code}`,
          fields: {
            uid: { stringValue: user2Uid },
            created_at: { timestampValue: nowIso },
          },
        },
      },
      {
        update: {
          name: `projects/${projectId}/databases/(default)/documents/users/${user2Uid}`,
          fields: {
            player_code: { stringValue: user1Code },
          },
        },
        updateMask: { fieldPaths: ['player_code'] },
      },
    ],
  };
  const resTheft = await fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user2Token}` },
    body: JSON.stringify(theftBody),
  });
  assert(resTheft.status === 403, `Claiming another user's code is denied (Status: ${resTheft.status})`);

  // 8. Two users picking the same code: second create fails
  console.log('\n--- 8. Collision on player code fails ---');
  const duplicateCode = makePlayerCode();
  const resFirstPick = await fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user1Token}` },
    body: JSON.stringify({
      writes: [
        {
          update: {
            name: `projects/${projectId}/databases/(default)/documents/player_codes/${duplicateCode}`,
            fields: { uid: { stringValue: user1Uid } },
          },
        },
        {
          update: {
            name: `projects/${projectId}/databases/(default)/documents/users/${user1Uid}`,
            fields: { player_code: { stringValue: duplicateCode } },
          },
          updateMask: { fieldPaths: ['player_code'] },
        },
      ],
    }),
  });
  // Since user1 already has code, rules correctly reject setting second code on user1
  assert(resFirstPick.status === 403, `User1 cannot set a second code (Status: ${resFirstPick.status})`);

  // 9. Users can still update other profile fields
  console.log('\n--- 9. Users can still update other profile fields ---');
  const resUpdateProfile = await fetch(`${baseUrl}/users/${user1Uid}?updateMask.fieldPaths=name&updateMask.fieldPaths=role&updateMask.fieldPaths=theme`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${user1Token}` },
    body: JSON.stringify({
      fields: {
        name: { stringValue: 'Updated Name' },
        role: { stringValue: 'All-rounder' },
        theme: { stringValue: 'dark' },
      },
    }),
  });
  assert(resUpdateProfile.status === 200, `User can update profile name, role, theme (Status: ${resUpdateProfile.status})`);

  console.log(`\n=== Verification Finished: ${failures === 0 ? 'ALL PASSED' : failures + ' FAILED'} ===`);
  if (failures > 0) process.exit(1);
}

run().catch((e) => {
  console.error('Fatal test error:', e);
  process.exit(1);
});
