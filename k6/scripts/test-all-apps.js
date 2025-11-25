import http from 'k6/http';
import { check, sleep, group } from 'k6';
import { Rate, Counter, Trend } from 'k6/metrics';

// Custom metrics for each app
const errorRateGo = new Rate('errors_go');
const errorRateExpress = new Rate('errors_express');
const errorRateElysia = new Rate('errors_elysia');

const requestCounterGo = new Counter('requests_go');
const requestCounterExpress = new Counter('requests_express');
const requestCounterElysia = new Counter('requests_elysia');

const requestDurationGo = new Trend('request_duration_go');
const requestDurationExpress = new Trend('request_duration_express');
const requestDurationElysia = new Trend('request_duration_elysia');

// Test configuration
export const options = {
  stages: [
    { duration: '30s', target: 10 },   // Ramp-up to 10 users
    { duration: '1m', target: 25 },    // Ramp-up to 25 users
    { duration: '2m', target: 50 },    // Ramp-up to 50 users
    { duration: '3m', target: 50 },    // Stay at 50 users
    { duration: '1m', target: 0 },     // Ramp-down to 0 users
  ],
  thresholds: {
    http_req_duration: ['p(95)<5000'], // 95% of requests should be below 5s
    http_req_failed: ['rate<0.1'],     // Error rate should be below 10%
    errors_go: ['rate<0.1'],
    errors_express: ['rate<0.1'],
    errors_elysia: ['rate<0.1'],
  },
};

const GO_APP_URL = __ENV.GO_APP_URL || 'http://app:8080';
const EXPRESS_APP_URL = __ENV.TS_APP_URL || 'http://ts-app:8080';
const ELYSIA_APP_URL = __ENV.TS_ELYSIA_APP_URL || 'http://ts-elysia-app:8080';

function testApp(baseUrl, appName, errorRate, requestCounter, requestDuration) {
  group(`${appName} - Health Check`, function () {
    const res = http.get(`${baseUrl}/health`);
    check(res, {
      [`${appName} health status is 200`]: (r) => r.status === 200,
      [`${appName} health returns healthy`]: (r) => {
        try {
          return JSON.parse(r.body).status === 'healthy';
        } catch (e) {
          return false;
        }
      },
    }) || errorRate.add(1);
    requestCounter.add(1);
  });

  sleep(0.5);

  group(`${appName} - Stats`, function () {
    const res = http.get(`${baseUrl}/stats`);
    check(res, {
      [`${appName} stats status is 200`]: (r) => r.status === 200,
      [`${appName} stats returns data`]: (r) => {
        try {
          const body = JSON.parse(r.body);
          return body.stats !== undefined;
        } catch (e) {
          return false;
        }
      },
    }) || errorRate.add(1);
    requestCounter.add(1);
  });

  sleep(0.5);

  group(`${appName} - Import`, function () {
    const importStart = Date.now();
    const res = http.post(`${baseUrl}/run`, '', {
      headers: { 'Content-Type': 'application/json' },
      timeout: '120s',
    });
    const importDurationMs = Date.now() - importStart;

    check(res, {
      [`${appName} import status is 200`]: (r) => r.status === 200,
      [`${appName} import returns success`]: (r) => {
        try {
          const body = JSON.parse(r.body);
          return body.success === true;
        } catch (e) {
          return false;
        }
      },
      [`${appName} import duration is acceptable`]: () => importDurationMs < 120000,
    }) || errorRate.add(1);
    requestCounter.add(1);
    requestDuration.add(importDurationMs);
  });

  sleep(1);

  group(`${appName} - Verify Stats After Import`, function () {
    const res = http.get(`${baseUrl}/stats`);
    check(res, {
      [`${appName} stats after import status is 200`]: (r) => r.status === 200,
      [`${appName} stats show imported data`]: (r) => {
        try {
          const body = JSON.parse(r.body);
          const stats = body.stats;
          return stats.vehicles > 0 || stats.sellers > 0;
        } catch (e) {
          return false;
        }
      },
    }) || errorRate.add(1);
    requestCounter.add(1);
  });
}

export default function () {
  const appChoice = Math.floor(Math.random() * 3);

  // Distribute load across all three apps
  switch (appChoice) {
    case 0:
      testApp(GO_APP_URL, 'Go', errorRateGo, requestCounterGo, requestDurationGo);
      break;
    case 1:
      testApp(EXPRESS_APP_URL, 'Express', errorRateExpress, requestCounterExpress, requestDurationExpress);
      break;
    case 2:
      testApp(ELYSIA_APP_URL, 'Elysia', errorRateElysia, requestCounterElysia, requestDurationElysia);
      break;
  }

  sleep(1);
}

export function handleSummary(data) {
  console.log('\n=== Performance Comparison Summary ===\n');
  
  const goErrors = data.metrics.errors_go ? data.metrics.errors_go.values.rate : 0;
  const expressErrors = data.metrics.errors_express ? data.metrics.errors_express.values.rate : 0;
  const elysiaErrors = data.metrics.errors_elysia ? data.metrics.errors_elysia.values.rate : 0;

  const goRequests = data.metrics.requests_go ? data.metrics.requests_go.values.count : 0;
  const expressRequests = data.metrics.requests_express ? data.metrics.requests_express.values.count : 0;
  const elysiaRequests = data.metrics.requests_elysia ? data.metrics.requests_elysia.values.count : 0;

  const goDuration = data.metrics.request_duration_go ? data.metrics.request_duration_go.values : null;
  const expressDuration = data.metrics.request_duration_express ? data.metrics.request_duration_express.values : null;
  const elysiaDuration = data.metrics.request_duration_elysia ? data.metrics.request_duration_elysia.values : null;

  console.log('Go Application:');
  console.log(`  Total Requests: ${goRequests}`);
  console.log(`  Error Rate: ${(goErrors * 100).toFixed(2)}%`);
  if (goDuration) {
    console.log(`  Avg Duration: ${goDuration.avg.toFixed(2)}ms`);
    console.log(`  P95 Duration: ${goDuration.p95.toFixed(2)}ms`);
  }

  console.log('\nExpress Application:');
  console.log(`  Total Requests: ${expressRequests}`);
  console.log(`  Error Rate: ${(expressErrors * 100).toFixed(2)}%`);
  if (expressDuration) {
    console.log(`  Avg Duration: ${expressDuration.avg.toFixed(2)}ms`);
    console.log(`  P95 Duration: ${expressDuration.p95.toFixed(2)}ms`);
  }

  console.log('\nElysia Application:');
  console.log(`  Total Requests: ${elysiaRequests}`);
  console.log(`  Error Rate: ${(elysiaErrors * 100).toFixed(2)}%`);
  if (elysiaDuration) {
    console.log(`  Avg Duration: ${elysiaDuration.avg.toFixed(2)}ms`);
    console.log(`  P95 Duration: ${elysiaDuration.p95.toFixed(2)}ms`);
  }

  return {
    'stdout': JSON.stringify(data, null, 2),
  };
}

