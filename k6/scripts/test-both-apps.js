import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend, Counter } from 'k6/metrics';

// Custom metrics
const goErrorRate = new Rate('go_errors');
const tsErrorRate = new Rate('ts_errors');
const goRequestDuration = new Trend('go_request_duration');
const tsRequestDuration = new Trend('ts_request_duration');
const goRequestCount = new Counter('go_requests_total');
const tsRequestCount = new Counter('ts_requests_total');

export const options = {
  stages: [
    { duration: '30s', target: 10 },
    { duration: '1m', target: 50 },
    { duration: '2m', target: 100 },
    { duration: '1m', target: 50 },
    { duration: '30s', target: 0 },
  ],
  thresholds: {
    'http_req_duration{app:go}': ['p(95)<30000', 'p(99)<60000'], // 95% of requests < 30s, 99% < 60s (run endpoint is heavy)
    'http_req_duration{app:ts}': ['p(95)<30000', 'p(99)<60000'], // 95% of requests < 30s, 99% < 60s (run endpoint is heavy)
    'http_req_failed{app:go}': ['rate<0.01'],
    'http_req_failed{app:ts}': ['rate<0.01'],
  },
  ext: {
    loadimpact: {
      name: 'Both Apps Comparison Test',
    },
  },
};

const GO_URL = __ENV.GO_URL || 'http://app:8080';
const TS_URL = __ENV.TS_URL || 'http://ts-app:8080';

export default function () {
  // Test Go app /run endpoint (POST) - main route
  let res = http.post(`${GO_URL}/run`, null, { tags: { app: 'go' } });
  let success = check(res, {
    'go run status is 200': (r) => r.status === 200,
    'go run has success field': (r) => r.json('success') !== undefined,
    'go run has duration': (r) => r.json('duration') !== undefined,
  });
  goErrorRate.add(!success);
  goRequestDuration.add(res.timings.duration);
  goRequestCount.add(1);
  sleep(1);

  // Test TypeScript app /run endpoint (POST) - main route
  res = http.post(`${TS_URL}/run`, null, { tags: { app: 'ts' } });
  success = check(res, {
    'ts run status is 200': (r) => r.status === 200,
    'ts run has success field': (r) => r.json('success') !== undefined,
    'ts run has duration': (r) => r.json('duration') !== undefined,
  });
  tsErrorRate.add(!success);
  tsRequestDuration.add(res.timings.duration);
  tsRequestCount.add(1);
  sleep(1);
}

export function handleSummary(data) {
  return {
    'stdout': textSummary(data),
  };
}

function textSummary(data) {
  const goAvg = data.metrics.go_request_duration?.values?.avg || 0;
  const tsAvg = data.metrics.ts_request_duration?.values?.avg || 0;
  const goP95 = data.metrics.go_request_duration?.values?.['p(95)'] || 0;
  const tsP95 = data.metrics.ts_request_duration?.values?.['p(95)'] || 0;
  
  return `
    ============================================
    Performance Comparison Summary
    ============================================
    Go App:
      Total Requests: ${data.metrics.go_requests_total?.values?.count || 0}
      Avg Response Time: ${goAvg.toFixed(2)}ms
      P95 Response Time: ${goP95.toFixed(2)}ms
      Error Rate: ${(data.metrics.go_errors?.values?.rate || 0) * 100}%
    
    TypeScript App:
      Total Requests: ${data.metrics.ts_requests_total?.values?.count || 0}
      Avg Response Time: ${tsAvg.toFixed(2)}ms
      P95 Response Time: ${tsP95.toFixed(2)}ms
      Error Rate: ${(data.metrics.ts_errors?.values?.rate || 0) * 100}%
    
    Winner: ${goAvg < tsAvg ? 'Go App' : 'TypeScript App'} (faster avg response)
    ============================================
  `;
}

