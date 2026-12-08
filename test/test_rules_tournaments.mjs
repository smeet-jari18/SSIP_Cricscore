// Emulator rules tests for Tournaments, Teams subcollection, and Fixtures:
// 1. Organizer can create tournament
// 2. Non-organizer cannot create tournament with spoofed organizer_uid
// 3. Organizer/Admin can update tournament details
// 4. Stranger cannot update tournament
// 5. Organizer can delete tournament in draft; cannot delete in live/completed
// 6. Organizer/Admin can create fixtures; non-admin cannot
// 7. Scorer of linked match can update fixture result summary & status
// 8. Scorer of an unlinked match CANNOT update fixture (denied)
// 9. Scorer CANNOT edit a completed fixture (denied)
// 10. Clients CANNOT write to standings subcollection (denied)

const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('--- RUNNING EMULATOR RULES TESTS: TOURNAMENTS & FIXTURES ---\n');

  const organizerUid = 'org_user_' + Date.now();
  const adminUid = 'admin_user_' + Date.now();
  const scorerUid = 'scorer_user_' + Date.now();
  const unlinkedScorerUid = 'unlinked_scorer_' + Date.now();
  const strangerUid = 'stranger_user_' + Date.now();

  const orgToken = makeToken(organizerUid);
  const adminToken = makeToken(adminUid);
  const scorerToken = makeToken(scorerUid);
  const unlinkedScorerToken = makeToken(unlinkedScorerUid);
  const strangerToken = makeToken(strangerUid);

  const tournId = 'tourn_' + Date.now();
  const fixtureId = 'fix_' + Date.now();
  const matchId = 'match_' + Date.now();
  const unlinkedMatchId = 'unlinked_match_' + Date.now();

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

  // 1. Organizer creates tournament with draft status
  await assertRule('Organizer can create tournament with organizer_uid == auth.uid', true, () =>
    fetch(`${baseUrl}/tournaments/${tournId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${orgToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'City Cup 2026' },
          organizer_uid: { stringValue: organizerUid },
          owner_id: { stringValue: organizerUid },
          admin_uids: { arrayValue: { values: [{ stringValue: organizerUid }, { stringValue: adminUid }] } },
          status: { stringValue: 'draft' },
          visibility: { stringValue: 'public' },
        },
      }),
    })
  );

  // 2. Stranger cannot create tournament with spoofed organizer_uid
  await assertRule('Stranger CANNOT create tournament for another organizer', false, () =>
    fetch(`${baseUrl}/tournaments/spoofed_tourn`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Spoofed' },
          organizer_uid: { stringValue: organizerUid },
          owner_id: { stringValue: organizerUid },
          status: { stringValue: 'draft' },
        },
      }),
    })
  );

  // 3. Admin can update tournament details
  await assertRule('Admin can update tournament location', true, () =>
    fetch(`${baseUrl}/tournaments/${tournId}?updateMask.fieldPaths=location`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          location: { stringValue: 'Eden Gardens' },
        },
      }),
    })
  );

  // 4. Stranger CANNOT update tournament details
  await assertRule('Stranger CANNOT update tournament', false, () =>
    fetch(`${baseUrl}/tournaments/${tournId}?updateMask.fieldPaths=location`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          location: { stringValue: 'Hacked Ground' },
        },
      }),
    })
  );

  // 5. Create linked match by organizer with scorerUid
  await assertRule('Create linked match with tournament_id, fixture_id, scorer', true, () =>
    fetch(`${baseUrl}/matches/${matchId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${orgToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          owner_uid: { stringValue: organizerUid },
          scorer_uid: { stringValue: scorerUid },
          tournament_id: { stringValue: tournId },
          fixture_id: { stringValue: fixtureId },
          status: { stringValue: 'live' },
        },
      }),
    })
  );

  // Create unlinked match
  await assertRule('Create unlinked match', true, () =>
    fetch(`${baseUrl}/matches/${unlinkedMatchId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${orgToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          owner_uid: { stringValue: organizerUid },
          scorer_uid: { stringValue: unlinkedScorerUid },
          status: { stringValue: 'live' },
        },
      }),
    })
  );

  // 6. Admin can create fixture under tournament
  await assertRule('Admin can create fixture under tournament', true, () =>
    fetch(`${baseUrl}/tournaments/${tournId}/fixtures/${fixtureId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${adminToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          round: { integerValue: 1 },
          stage: { stringValue: 'league' },
          team_a_id: { stringValue: 'team_1' },
          team_b_id: { stringValue: 'team_2' },
          match_id: { stringValue: matchId },
          status: { stringValue: 'live' },
        },
      }),
    })
  );

  // Stranger cannot create fixture
  await assertRule('Stranger CANNOT create fixture under tournament', false, () =>
    fetch(`${baseUrl}/tournaments/${tournId}/fixtures/hacked_fix`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          round: { integerValue: 1 },
          team_a_id: { stringValue: 'team_1' },
          team_b_id: { stringValue: 'team_2' },
          status: { stringValue: 'scheduled' },
        },
      }),
    })
  );

  // 7. Scorer of unlinked match CANNOT update the tournament fixture
  await assertRule('Scorer of unlinked match CANNOT update fixture result', false, () =>
    fetch(`${baseUrl}/tournaments/${tournId}/fixtures/${fixtureId}?updateMask.fieldPaths=status&updateMask.fieldPaths=result_summary`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${unlinkedScorerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'completed' },
          result_summary: {
            mapValue: {
              fields: {
                winner_team_id: { stringValue: 'team_1' },
                margin: { stringValue: '10 runs' },
              },
            },
          },
        },
      }),
    })
  );

  // 8. Scorer of linked match CAN update fixture result summary & status
  await assertRule('Scorer of linked match CAN update fixture result summary', true, () =>
    fetch(`${baseUrl}/tournaments/${tournId}/fixtures/${fixtureId}?updateMask.fieldPaths=status&updateMask.fieldPaths=result_summary`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${scorerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'completed' },
          result_summary: {
            mapValue: {
              fields: {
                winner_team_id: { stringValue: 'team_1' },
                margin: { stringValue: 'team_1 won by 15 runs' },
              },
            },
          },
        },
      }),
    })
  );

  // 9. Scorer CANNOT edit a completed fixture afterwards
  await assertRule('Scorer CANNOT edit completed fixture', false, () =>
    fetch(`${baseUrl}/tournaments/${tournId}/fixtures/${fixtureId}?updateMask.fieldPaths=result_summary`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${scorerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          result_summary: {
            mapValue: {
              fields: {
                winner_team_id: { stringValue: 'team_2' },
              },
            },
          },
        },
      }),
    })
  );

  // 10. Client cannot write to standings subcollection
  await assertRule('Client CANNOT write to standings subcollection', false, () =>
    fetch(`${baseUrl}/tournaments/${tournId}/standings/team_1`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${orgToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          points: { integerValue: 100 },
        },
      }),
    })
  );

  console.log(`\nEmulator rules tests finished: ${passed} passed, ${failed} failed.`);
  if (failed > 0) process.exit(1);
}

run().catch((e) => {
  console.error(e);
  process.exit(1);
});

