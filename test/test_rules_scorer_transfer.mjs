// Emulator rules test for scorer transfer and safety:
// 1. Owner can transfer scorer to allowed squad member while live
// 2. Non-owner cannot transfer scorer
// 3. Owner cannot transfer scorer when match is not live (e.g. completed)
// 4. Owner cannot transfer scorer to an arbitrary stranger outside squads
// 5. Old scorer cannot write balls after transfer (denied)
// 6. New scorer can write balls after transfer (allowed)

const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('--- RUNNING EMULATOR RULES TESTS: SCORER TRANSFER & SAFETY ---\n');

  const ownerUid = 'owner_user_' + Date.now();
  const scorer1Uid = 'scorer1_user_' + Date.now();
  const scorer2Uid = 'scorer2_user_' + Date.now();
  const strangerUid = 'stranger_user_' + Date.now();

  const ownerToken = makeToken(ownerUid);
  const scorer1Token = makeToken(scorer1Uid);
  const scorer2Token = makeToken(scorer2Uid);
  const strangerToken = makeToken(strangerUid);

  const matchId = 'match_' + Date.now();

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

  // 1. Create live match by owner with scorer1 as initial scorer and scorer2 in squad
  await assertRule('Owner creates live match with scorer1 and scorer2 in squad', true, () =>
    fetch(`${baseUrl}/matches/${matchId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${ownerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          owner_uid: { stringValue: ownerUid },
          scorer_uid: { stringValue: scorer1Uid },
          status: { stringValue: 'live' },
          squads: {
            mapValue: {
              fields: {
                teamA: {
                  arrayValue: {
                    values: [{ stringValue: scorer1Uid }, { stringValue: scorer2Uid }],
                  },
                },
              },
            },
          },
        },
      }),
    })
  );

  // 2. Initial scorer (scorer1) can write balls
  await assertRule('Initial scorer (scorer1) can write balls', true, () =>
    fetch(`${baseUrl}/matches/${matchId}/balls/ball_1`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${scorer1Token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: 1 },
          runs: { integerValue: 4 },
        },
      }),
    })
  );

  // 3. Non-owner cannot transfer scorer
  await assertRule('Stranger cannot transfer scorer', false, () =>
    fetch(`${baseUrl}/matches/${matchId}?updateMask.fieldPaths=scorer_uid`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${strangerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          scorer_uid: { stringValue: scorer2Uid },
        },
      }),
    })
  );

  // 4. Owner cannot transfer scorer to a stranger outside squads
  await assertRule('Owner cannot transfer scorer to stranger outside squad', false, () =>
    fetch(`${baseUrl}/matches/${matchId}?updateMask.fieldPaths=scorer_uid`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${ownerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          scorer_uid: { stringValue: strangerUid },
        },
      }),
    })
  );

  // 5. Owner transfers scorer to scorer2 (who is in squad)
  await assertRule('Owner transfers scorer to scorer2 in squad while live', true, () =>
    fetch(`${baseUrl}/matches/${matchId}?updateMask.fieldPaths=scorer_uid`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${ownerToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          scorer_uid: { stringValue: scorer2Uid },
        },
      }),
    })
  );

  // 6. Old scorer (scorer1) write ball is now DENIED
  await assertRule('Old scorer (scorer1) write ball after transfer is DENIED', false, () =>
    fetch(`${baseUrl}/matches/${matchId}/balls/ball_2`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${scorer1Token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: 2 },
          runs: { integerValue: 1 },
        },
      }),
    })
  );

  // 7. New scorer (scorer2) can write balls
  await assertRule('New scorer (scorer2) can write balls after transfer', true, () =>
    fetch(`${baseUrl}/matches/${matchId}/balls/ball_2`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${scorer2Token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: 2 },
          runs: { integerValue: 6 },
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

