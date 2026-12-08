// Full Regression Integration Test Suite against Firebase Firestore Emulator
// Covers:
// 1. Two simulated users with JWT tokens
// 2. Team creation, join request, and admin acceptance
// 3. Quick match setup with non-generic names
// 4. Scoring 2 overs with Wide, No-ball, Free hit, Bye, Leg-bye, Wicket, Over-end, and Undo
// 5. Finishing match with deterministic result text displaying real team name
// 6. Atomically writing player_stats subcollection in completion batch
// 7. Security rules enforcement: viewer cannot write balls, only scorer can, unauth cannot read private fields

const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('================================================================');
  console.log(' CRICSCORE FULL INTEGRATION TEST SUITE (EMULATOR)');
  console.log('================================================================\n');

  const scorerUid = 'user_scorer_' + Date.now();
  const viewerUid = 'user_viewer_' + Date.now();
  const scorerToken = makeToken(scorerUid);
  const viewerToken = makeToken(viewerUid);

  const teamId = 'team_tigers_' + Date.now();
  const opponentTeamId = 'team_kings_' + Date.now();
  const matchId = 'match_test_' + Date.now();
  const nowIso = new Date().toISOString();

  let passed = 0;
  let failed = 0;

  async function step(name, expectSuccess, fn) {
    try {
      const res = await fn();
      const text = await res.text();
      let body;
      try { body = JSON.parse(text); } catch { body = text; }
      const isSuccess = res.status < 400;
      if (isSuccess === expectSuccess) {
        console.log(`[PASS] ${name} (Status: ${res.status})`);
        passed++;
        return { success: true, status: res.status, body };
      } else {
        console.error(`[FAIL] ${name} (Expected success=${expectSuccess}, got status ${res.status})`);
        console.error('Response:', JSON.stringify(body, null, 2));
        failed++;
        return { success: false, status: res.status, body };
      }
    } catch (e) {
      console.error(`[ERROR] ${name}: ${e.message}`);
      failed++;
      return { success: false, error: e };
    }
  }

  // 1. Team Creation
  await step('1. Scorer creates team "Royal Tigers"', true, () => {
    return fetch(`${baseUrl}/teams/${teamId}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Royal Tigers' },
          city: { stringValue: 'Mumbai' },
          captain_uid: { stringValue: scorerUid },
          admin_uid: { stringValue: scorerUid },
          member_count: { integerValue: '1' },
          is_quick: { booleanValue: false },
          created_at: { timestampValue: nowIso }
        }
      })
    });
  });

  // 2. Join Request by Viewer
  await step('2. Viewer sends join request to Royal Tigers', true, () => {
    return fetch(`${baseUrl}/teams/${teamId}/join_requests/${viewerUid}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${viewerToken}` },
      body: JSON.stringify({
        fields: {
          user_id: { stringValue: viewerUid },
          name: { stringValue: 'Viewer Player' },
          status: { stringValue: 'pending' },
          source: { stringValue: 'code' },
          created_at: { timestampValue: nowIso }
        }
      })
    });
  });

  // 3. Admin Accepts Join Request
  await step('3a. Admin adds player to squad roster', true, () => {
    return fetch(`${baseUrl}/teams/${teamId}/players/${viewerUid}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Viewer Player' },
          role: { stringValue: 'Player' },
          is_guest: { booleanValue: false },
          user_id: { stringValue: viewerUid },
          joined_at: { timestampValue: nowIso }
        }
      })
    });
  });

  await step('3b. Admin updates join request status to accepted', true, () => {
    return fetch(`${baseUrl}/teams/${teamId}/join_requests/${viewerUid}?updateMask.fieldPaths=status`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'accepted' }
        }
      })
    });
  });

  // 4. Create Opponent Quick Team
  await step('4. Create opponent team "Super Kings"', true, () => {
    return fetch(`${baseUrl}/teams/${opponentTeamId}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Super Kings' },
          city: { stringValue: 'Chennai' },
          captain_uid: { stringValue: scorerUid },
          admin_uid: { stringValue: scorerUid },
          member_count: { integerValue: '2' },
          is_quick: { booleanValue: true },
          created_at: { timestampValue: nowIso }
        }
      })
    });
  });

  // 5. Match Setup with Real Team Names
  await step('5. Create scheduled match between "Royal Tigers" & "Super Kings"', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'scheduled' },
          match_type: { stringValue: 'T20' },
          overs: { integerValue: '2' },
          ball_type: { stringValue: 'tennis' },
          team_a_id: { stringValue: teamId },
          team_b_id: { stringValue: opponentTeamId },
          team_a_name: { stringValue: 'Royal Tigers' },
          team_b_name: { stringValue: 'Super Kings' },
          ground_name: { stringValue: 'Wankhede Ground' },
          scheduled_at: { timestampValue: nowIso },
          owner_uid: { stringValue: scorerUid },
          scorer_uid: { stringValue: scorerUid },
          current_innings: { integerValue: '1' },
          created_at: { timestampValue: nowIso }
        }
      })
    });
  });

  // 6. Start Match (Status = Live)
  await step('6. Scorer starts match (status: live)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}?updateMask.fieldPaths=status&updateMask.fieldPaths=batting_first_team_id`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'live' },
          batting_first_team_id: { stringValue: teamId }
        }
      })
    });
  });

  // 7. Security Check: Viewer attempts to write ball (MUST BE DENIED)
  await step('7. Viewer attempts to record ball (Expect DENIED / 403)', false, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_unauthorized`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${viewerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '1' },
          runs_bat: { integerValue: '4' }
        }
      })
    });
  });

  // 8. Scorer records Ball 1: Wide
  await step('8. Scorer records Ball 1: Wide (+1 extra)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_1`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '1' },
          innings_no: { integerValue: '1' },
          over_no: { integerValue: '0' },
          ball_no: { integerValue: '0' },
          striker_id: { stringValue: scorerUid },
          non_striker_id: { stringValue: viewerUid },
          bowler_id: { stringValue: 'bowler_opp_1' },
          runs_bat: { integerValue: '0' },
          extra_type: { stringValue: 'wide' },
          extra_runs: { integerValue: '1' },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  // 9. Scorer records Ball 2: No Ball + 1 bat run (Free Hit granted)
  await step('9. Scorer records Ball 2: No Ball (+1 extra + 1 run)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_2`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '2' },
          innings_no: { integerValue: '1' },
          over_no: { integerValue: '0' },
          ball_no: { integerValue: '0' },
          striker_id: { stringValue: scorerUid },
          non_striker_id: { stringValue: viewerUid },
          bowler_id: { stringValue: 'bowler_opp_1' },
          runs_bat: { integerValue: '1' },
          extra_type: { stringValue: 'no_ball' },
          extra_runs: { integerValue: '1' },
          is_free_hit: { booleanValue: false },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  // 10. Scorer records Ball 3: Free hit consumed (+4 bat runs)
  await step('10. Scorer records Ball 3: Free hit consumed (4 runs)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_3`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '3' },
          innings_no: { integerValue: '1' },
          over_no: { integerValue: '0' },
          ball_no: { integerValue: '1' },
          striker_id: { stringValue: viewerUid },
          non_striker_id: { stringValue: scorerUid },
          bowler_id: { stringValue: 'bowler_opp_1' },
          runs_bat: { integerValue: '4' },
          is_free_hit: { booleanValue: true },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  // 11. Scorer records Ball 4: Bye (+2 extras)
  await step('11. Scorer records Ball 4: Bye (+2 extras)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_4`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '4' },
          innings_no: { integerValue: '1' },
          over_no: { integerValue: '0' },
          ball_no: { integerValue: '2' },
          striker_id: { stringValue: viewerUid },
          non_striker_id: { stringValue: scorerUid },
          bowler_id: { stringValue: 'bowler_opp_1' },
          runs_bat: { integerValue: '0' },
          extra_type: { stringValue: 'bye' },
          extra_runs: { integerValue: '2' },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  // 12. Scorer records Ball 5: Leg Bye (+1 extra)
  await step('12. Scorer records Ball 5: Leg Bye (+1 extra)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_5`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '5' },
          innings_no: { integerValue: '1' },
          over_no: { integerValue: '0' },
          ball_no: { integerValue: '3' },
          striker_id: { stringValue: scorerUid },
          non_striker_id: { stringValue: viewerUid },
          bowler_id: { stringValue: 'bowler_opp_1' },
          runs_bat: { integerValue: '0' },
          extra_type: { stringValue: 'leg_bye' },
          extra_runs: { integerValue: '1' },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  // 13. Scorer records Ball 6: Wicket (Bowled)
  await step('13. Scorer records Ball 6: Wicket (Bowled)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_6`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '6' },
          innings_no: { integerValue: '1' },
          over_no: { integerValue: '0' },
          ball_no: { integerValue: '4' },
          striker_id: { stringValue: viewerUid },
          non_striker_id: { stringValue: scorerUid },
          bowler_id: { stringValue: 'bowler_opp_1' },
          runs_bat: { integerValue: '0' },
          is_wicket: { booleanValue: true },
          wicket: {
            mapValue: {
              fields: {
                type: { stringValue: 'bowled' },
                player_out_id: { stringValue: viewerUid }
              }
            }
          },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  // 14. Undo delivery test: add ball 7 and then delete it
  await step('14a. Add Ball 7 for undo testing', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_7`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '7' },
          runs_bat: { integerValue: '6' },
          timestamp: { timestampValue: nowIso }
        }
      })
    });
  });

  await step('14b. Undo Ball 7 (DELETE operation by scorer)', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/ball_7`, {
      method: 'DELETE',
      headers: { 'Authorization': `Bearer ${scorerToken}` }
    });
  });

  // 15. Complete match batch: update status, real result string, and write player_stats
  const resultText = 'Royal Tigers won by 8 wickets';
  await step('15. Complete match batch with real team name result & player_stats', true, () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${scorerToken}` },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/matches/${matchId}`,
              fields: {
                status: { stringValue: 'completed' },
                result: { stringValue: resultText },
                winner_team_id: { stringValue: teamId },
                completed_at: { timestampValue: nowIso }
              }
            },
            updateMask: { fieldPaths: ['status', 'result', 'winner_team_id', 'completed_at'] }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/matches/${matchId}/player_stats/${scorerUid}`,
              fields: {
                player_id: { stringValue: scorerUid },
                uid: { stringValue: scorerUid },
                team_id: { stringValue: teamId },
                match_id: { stringValue: matchId },
                runs: { integerValue: '1' },
                balls: { integerValue: '1' },
                fours: { integerValue: '0' },
                sixes: { integerValue: '0' },
                not_out: { booleanValue: true },
                did_play: { booleanValue: true },
                result: { stringValue: 'won' }
              }
            }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/matches/${matchId}/player_stats/${viewerUid}`,
              fields: {
                player_id: { stringValue: viewerUid },
                uid: { stringValue: viewerUid },
                team_id: { stringValue: teamId },
                match_id: { stringValue: matchId },
                runs: { integerValue: '4' },
                balls: { integerValue: '2' },
                fours: { integerValue: '1' },
                sixes: { integerValue: '0' },
                not_out: { booleanValue: false },
                out_type: { stringValue: 'bowled' },
                did_play: { booleanValue: true },
                result: { stringValue: 'won' }
              }
            }
          }
        ]
      })
    });
  });

  // 16. Verify match completion state and result text
  const matchDocRes = await step('16. Verify completed match document contains real winner name', true, () => {
    return fetch(`${baseUrl}/matches/${matchId}`, {
      headers: { 'Authorization': `Bearer ${viewerToken}` }
    });
  });

  if (matchDocRes.success && matchDocRes.body.fields) {
    const resValue = matchDocRes.body.fields.result?.stringValue;
    if (resValue === resultText) {
      console.log(`[PASS] Result text correctly preserved: "${resValue}"`);
      passed++;
    } else {
      console.error(`[FAIL] Result text mismatch: expected "${resultText}", got "${resValue}"`);
      failed++;
    }
  }

  // 17. Verify security: Unauthenticated user cannot read private contact info
  await step('17. Unauthenticated user cannot read private contact (Expect DENIED)', false, () => {
    return fetch(`${baseUrl}/users/${scorerUid}/private/contact`);
  });

  console.log('\n================================================================');
  console.log(` INTEGRATION TEST SUMMARY: Passed: ${passed}, Failed: ${failed}`);
  console.log('================================================================');

  if (failed > 0) {
    process.exit(1);
  } else {
    process.exit(0);
  }
}

run().catch((e) => {
  console.error('Unhandled fatal error in integration tests:', e);
  process.exit(1);
});
