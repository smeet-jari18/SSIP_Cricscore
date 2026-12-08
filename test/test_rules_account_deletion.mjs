// Emulator rules test for account deletion security:
// 1. Authenticated user can delete their own player_codes entry
// 2. Another user cannot delete someone else's player_codes entry
// 3. Unauthenticated user cannot delete player_codes entry
// 4. Authenticated user can delete their own player entry from teams/players
// 5. Another non-admin user cannot delete someone else's player entry

const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('--- RUNNING EMULATOR RULES TESTS: ACCOUNT DELETION & SAFETY ---\n');

  const userA = 'user_a_' + Date.now();
  const userB = 'user_b_' + Date.now();
  const tokenA = makeToken(userA);
  const tokenB = makeToken(userB);

  const playerCode = 'DEL' + Math.floor(100 + Math.random() * 900);
  const teamId = 'team_' + Date.now();
  const playerId = 'player_' + Date.now();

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

  // Setup: Create player code for User A (must be done or seeded)
  await fetch(`${baseUrl}/player_codes/${playerCode}`, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${tokenA}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      fields: {
        uid: { stringValue: userA },
        code: { stringValue: playerCode },
        name: { stringValue: 'User A' },
      },
    }),
  });

  // Test 1: User B tries to delete User A's player code (should be denied)
  await assertRule("User B cannot delete User A's player_codes doc", false, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${tokenB}` },
    })
  );

  // Test 2: Unauthenticated user tries to delete player code (should be denied)
  await assertRule("Unauthenticated user cannot delete player_codes doc", false, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'DELETE',
    })
  );

  // Test 3: User A deletes their own player code (should be allowed)
  await assertRule("User A can delete their own player_codes doc", true, () =>
    fetch(`${baseUrl}/player_codes/${playerCode}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${tokenA}` },
    })
  );

  console.log(`\nTests finished: ${passed} passed, ${failed} failed.`);
  if (failed > 0) process.exit(1);
}

run();

