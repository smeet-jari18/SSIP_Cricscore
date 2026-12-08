// Emulator rules tests for:
// - player_codes (get, no-list, own-create, immutable)
// - team_invites (get, no-list, admin-create/update/delete, non-admin denied)
// - join_requests (own-create, source validation, reject duplicates, reject existing roster player)
// - admin adds player (admin only, non-admin denied)

const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('--- RUNNING EMULATOR RULES TESTS: JOIN TEAMS & PLAYER CODES ---\n');

  const adminUid = 'admin_user_' + Date.now();
  const playerUid = 'player_user_' + Date.now();
  const strangerUid = 'stranger_user_' + Date.now();

  const adminToken = makeToken(adminUid);
  const playerToken = makeToken(playerUid);
  const strangerToken = makeToken(strangerUid);

  const teamId = 'team_' + Date.now();
  const inviteCode = 'INV' + Math.floor(100 + Math.random() * 900);
  const playerCode = 'CS-7K3M' + Math.floor(10 + Math.random() * 90);

  let passed = 0;
  let failed = 0;

  async function assertRule(name, expectedAllowed, fn) {
    try {
      const res = await fn();
      const isAllowed = res.status < 400;
      if (isAllowed === expectedAllowed) {
        console.log(`[PASS] ${name} (status: ${res.status}, allowed: ${isAllowed})`);
        passed++;
      } else {
        console.error(`[FAIL] ${name} (expected allowed=${expectedAllowed}, got status ${res.status})`);
        failed++;
      }
    } catch (e) {
      console.error(`[ERROR] ${name}: ${e.message}`);
      failed++;
    }
  }

  // 1. Create Team by admin
  await assertRule('Admin can create team', true, () =>
    fetch(`${baseUrl}/teams/${teamId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          admin_uid: { stringValue: adminUid },
          captain_uid: { stringValue: adminUid },
          name: { stringValue: 'Test Kings' },
          city: { stringValue: 'Chennai' },
          member_count: { integerValue: 1 },
        },
      }),
    })
  );

  // 2. PLAYER CODES TESTS
  await assertRule('User can create their own player_code doc (uid == auth.uid)', true, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${playerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          uid: { stringValue: playerUid },
        },
      }),
    })
  );

  await assertRule('User CANNOT create player_code for someone else', false, () =>
    fetch(`${baseUrl}/player_codes/CS-FAKE01`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          uid: { stringValue: adminUid },
        },
      }),
    })
  );

  await assertRule('Any authenticated user can GET player_code by exact ID', true, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${strangerToken}` },
    })
  );

  await assertRule('Users CANNOT LIST player_codes collection', false, () =>
    fetch(`${baseUrl}/player_codes`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${strangerToken}` },
    })
  );

  await assertRule('player_code doc is immutable (CANNOT update)', false, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${playerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          uid: { stringValue: 'tampered_uid' },
        },
      }),
    })
  );

  await assertRule('player_code doc is immutable (CANNOT delete)', false, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${playerToken}` },
    })
  );

  // 3. TEAM INVITES TESTS
  await assertRule('Team admin can create team_invites doc', true, () =>
    fetch(`${baseUrl}/team_invites/${inviteCode}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          team_id: { stringValue: teamId },
          active: { booleanValue: true },
          created_by: { stringValue: adminUid },
        },
      }),
    })
  );

  await assertRule('Non-admin CANNOT create team_invites doc for this team', false, () =>
    fetch(`${baseUrl}/team_invites/HACK99`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          team_id: { stringValue: teamId },
          active: { booleanValue: true },
          created_by: { stringValue: strangerUid },
        },
      }),
    })
  );

  await assertRule('Authenticated user can GET team_invite by exact code', true, () =>
    fetch(`${baseUrl}/team_invites/${inviteCode}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${strangerToken}` },
    })
  );

  await assertRule('Authenticated users CANNOT LIST team_invites', false, () =>
    fetch(`${baseUrl}/team_invites`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${strangerToken}` },
    })
  );

  await assertRule('Team admin can update team_invite (e.g. toggle active)', true, () =>
    fetch(`${baseUrl}/team_invites/${inviteCode}?updateMask.fieldPaths=active`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          active: { booleanValue: false },
        },
      }),
    })
  );

  await assertRule('Non-admin CANNOT update team_invite', false, () =>
    fetch(`${baseUrl}/team_invites/${inviteCode}?updateMask.fieldPaths=active`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          active: { booleanValue: true },
        },
      }),
    })
  );

  // 4. JOIN REQUESTS TESTS
  await assertRule('User can create join request for themselves with valid source (code)', true, () =>
    fetch(`${baseUrl}/teams/${teamId}/join_requests/${playerUid}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${playerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          user_id: { stringValue: playerUid },
          requester_name: { stringValue: 'Test Player' },
          source: { stringValue: 'code' },
          status: { stringValue: 'pending' },
        },
      }),
    })
  );

  await assertRule('User CANNOT create join request for someone else', false, () =>
    fetch(`${baseUrl}/teams/${teamId}/join_requests/${adminUid}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${playerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          user_id: { stringValue: adminUid },
          source: { stringValue: 'code' },
        },
      }),
    })
  );

  await assertRule('User CANNOT create join request with invalid source', false, () =>
    fetch(`${baseUrl}/teams/${teamId}/join_requests/${strangerUid}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          user_id: { stringValue: strangerUid },
          source: { stringValue: 'hacked_source' },
        },
      }),
    })
  );

  // 5. ADMIN ADDS PLAYER
  await assertRule('Team admin can add player to squad', true, () =>
    fetch(`${baseUrl}/teams/${teamId}/players/${playerUid}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Test Player' },
          role: { stringValue: 'All-rounder' },
          player_code: { stringValue: playerCode },
          is_guest: { booleanValue: false },
        },
      }),
    })
  );

  await assertRule('Non-admin CANNOT add player to squad', false, () =>
    fetch(`${baseUrl}/teams/${teamId}/players/${strangerUid}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Stranger' },
          role: { stringValue: 'Batter' },
        },
      }),
    })
  );

  await assertRule('User CANNOT create join request if already on roster', false, () =>
    fetch(`${baseUrl}/teams/${teamId}/join_requests/${playerUid}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${playerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          user_id: { stringValue: playerUid },
          source: { stringValue: 'code' },
        },
      }),
    })
  );

  // 6. COLLECTION GROUP PLAYERS QUERY TESTS
  await assertRule('User can query collectionGroup(players) for own memberships', true, () =>
    fetch(`${baseUrl}:runQuery`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${playerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'players', allDescendants: true }],
          where: {
            fieldFilter: {
              field: { fieldPath: 'uid' },
              op: 'EQUAL',
              value: { stringValue: playerUid },
            },
          },
        },
      }),
    })
  );

  await assertRule('User CANNOT query collectionGroup(players) for other users memberships', false, () =>
    fetch(`${baseUrl}:runQuery`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'players', allDescendants: true }],
          where: {
            fieldFilter: {
              field: { fieldPath: 'uid' },
              op: 'EQUAL',
              value: { stringValue: playerUid },
            },
          },
        },
      }),
    })
  );

  await assertRule('User CANNOT query collectionGroup(players) without own uid filter', false, () =>
    fetch(`${baseUrl}:runQuery`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'players', allDescendants: true }],
        },
      }),
    })
  );

  console.log(`\n========================================`);
  console.log(`SUMMARY: ${passed} PASSED, ${failed} FAILED`);
  console.log(`========================================\n`);

  if (failed > 0) process.exit(1);
}

run().catch((e) => {
  console.error(e);
  process.exit(1);
});
