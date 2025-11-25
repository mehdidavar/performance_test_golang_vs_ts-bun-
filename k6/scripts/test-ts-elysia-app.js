import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Counter, Trend } from 'k6/metrics';

// Custom metrics
const errorRate = new Rate('errors');
const requestCounter = new Counter('requests');
const requestDuration = new Trend('request_duration');

// Test configuration
export const options = {
  stages: [
    { duration: '30s', target: 10 },   // Ramp-up to 10 users
    { duration: '1m', target: 50 },    // Ramp-up to 50 users
    { duration: '2m', target: 100 },   // Ramp-up to 100 users
    { duration: '3m', target: 100 },   // Stay at 100 users
    { duration: '1m', target: 0 },     // Ramp-down to 0 users
  ],
  thresholds: {
    http_req_duration: ['p(95)<5000'], // 95% of requests should be below 5s
    http_req_failed: ['rate<0.1'],     // Error rate should be below 10%
    errors: ['rate<0.1'],              // Custom error rate should be below 10%
  },
};

const BASE_URL = __ENV.TS_ELYSIA_APP_URL || 'http://ts-elysia-app:8080';

export default function () {
  const testStart = Date.now();

  // Test 1: Health check
  let res = http.get(`${BASE_URL}/health`);
  check(res, {
    'health check status is 200': (r) => r.status === 200,
    'health check returns healthy': (r) => {
      try {
        return JSON.parse(r.body).status === 'healthy';
      } catch (e) {
        return false;
      }
    },
  }) || errorRate.add(1);
  requestCounter.add(1);

  sleep(1);

  // Test 2: Get stats
  res = http.get(`${BASE_URL}/stats`);
  check(res, {
    'stats status is 200': (r) => r.status === 200,
    'stats returns data': (r) => {
      try {
        const body = JSON.parse(r.body);
        return body.stats !== undefined;
      } catch (e) {
        return false;
      }
    },
  }) || errorRate.add(1);
  requestCounter.add(1);

  sleep(1);

  // Test 3: Import data (POST /run)
  const importStart = Date.now();
  res = http.post(`${BASE_URL}/run`, '', {
    headers: { 'Content-Type': 'application/json' },
    timeout: '120s',
  });
  const importDuration = Date.now() - importStart;

  check(res, {
    'import status is 200': (r) => r.status === 200,
    'import returns success': (r) => {
      try {
        const body = JSON.parse(r.body);
        return body.success === true;
      } catch (e) {
        return false;
      }
    },
    'import duration is acceptable': () => importDuration < 120000,
  }) || errorRate.add(1);
  requestCounter.add(1);
  requestDuration.add(importDuration);

  sleep(2);

  // Test 4: Verify stats after import
  res = http.get(`${BASE_URL}/stats`);
  check(res, {
    'stats after import status is 200': (r) => r.status === 200,
    'stats show imported data': (r) => {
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

  const totalDuration = Date.now() - testStart;
  requestDuration.add(totalDuration);

  sleep(1);
}

export function handleSummary(data) {
  return {
    'stdout': JSON.stringify(data, null, 2),
  };
}

