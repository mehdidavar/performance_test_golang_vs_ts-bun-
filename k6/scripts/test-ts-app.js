import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend, Counter } from 'k6/metrics';

// Custom metrics
const errorRate = new Rate('errors');
const requestDuration = new Trend('request_duration');
const requestCount = new Counter('requests_total');

// Get configuration from environment variables
const QUICK_TEST = __ENV.QUICK_TEST === 'true';
const TOTAL_REQUESTS = parseInt(__ENV.TOTAL_REQUESTS || '0');
const CONCURRENT_USERS = parseInt(__ENV.CONCURRENT_USERS || '1');

// Configure options based on test mode
let k6Options = {
  thresholds: {
    http_req_duration: ['p(95)<30000', 'p(99)<60000'], // 95% of requests < 30s, 99% < 60s (run endpoint is heavy)
    http_req_failed: ['rate<0.01'],                    // Error rate < 1%
    errors: ['rate<0.01'],
  },
  ext: {
    loadimpact: {
      name: QUICK_TEST ? 'TypeScript App Quick Test' : 'TypeScript App Performance Test',
    },
  },
};

// Quick test mode: use iterations
if (QUICK_TEST && TOTAL_REQUESTS > 0) {
  k6Options.vus = CONCURRENT_USERS;
  k6Options.iterations = TOTAL_REQUESTS;
} else if (!QUICK_TEST) {
  // Full test mode: use stages
  k6Options.stages = [
    { duration: '30s', target: 10 },   // Ramp up to 10 users
    { duration: '1m', target: 50 },    // Ramp up to 50 users
    { duration: '2m', target: 100 },   // Stay at 100 users
    { duration: '1m', target: 50 },    // Ramp down to 50 users
    { duration: '30s', target: 0 },    // Ramp down to 0 users
  ];
} else {
  // Default quick test: 5 requests, 1 user
  k6Options.vus = 1;
  k6Options.iterations = 5;
}

export const options = k6Options;

const BASE_URL = __ENV.BASE_URL || 'http://ts-app:8080';

export default function () {
  // Test run endpoint (POST) - main route
  let res = http.post(`${BASE_URL}/run`, null, {
    tags: { name: 'RunImport' },
  });
  let success = check(res, {
    'run status is 200': (r) => r.status === 200,
    'run has success field': (r) => r.json('success') !== undefined,
    'run has duration': (r) => r.json('duration') !== undefined,
  });
  errorRate.add(!success);
  requestDuration.add(res.timings.duration);
  requestCount.add(1);
  sleep(1);
}

export function handleSummary(data) {
  return {
    'stdout': textSummary(data, { indent: ' ', enableColors: true }),
  };
}

function textSummary(data, options) {
  const httpReqDuration = data.metrics.http_req_duration?.values || {};
  const requestsTotal = data.metrics.requests_total?.values?.count || 0;
  const httpReqFailed = data.metrics.http_req_failed?.values?.rate || 0;
  const avg = httpReqDuration.avg || 0;
  const p95 = httpReqDuration['p(95)'] || 0;
  const p99 = httpReqDuration['p(99)'] || 0;
  
  return `
    ============================================
    TypeScript App Performance Test Summary
    ============================================
    Total Requests: ${requestsTotal}
    Failed Requests: ${(httpReqFailed * 100).toFixed(2)}%
    Average Response Time: ${avg.toFixed(2)}ms
    P95 Response Time: ${p95.toFixed(2)}ms
    P99 Response Time: ${p99.toFixed(2)}ms
    ============================================
  `;
}

