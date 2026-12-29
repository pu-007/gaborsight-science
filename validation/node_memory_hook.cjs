// Preload hook for Node.js: records V8 heap/runtime memory at process exit.
// Usage: NODE_OPTIONS="--require <abs path>/node_memory_hook.cjs" node script.js
// Prints one "MEMJS {json}" line to stderr so stdout stays machine-readable.
'use strict';
const fs = require('fs');
const v8 = require('v8');
const { PerformanceObserver } = require('perf_hooks');

let gcCount = 0;
let gcDurationMs = 0;
let observer = null;
try {
  observer = new PerformanceObserver((list) => {
    for (const entry of list.getEntries()) {
      gcCount += 1;
      gcDurationMs += Number(entry.duration) || 0;
    }
  });
  observer.observe({ entryTypes: ['gc'] });
} catch (_) {
  observer = null;
}

process.on('exit', () => {
  try {
    if (observer) {
      for (const entry of observer.takeRecords()) {
        gcCount += 1;
        gcDurationMs += Number(entry.duration) || 0;
      }
    }
  } catch (_) {
    // Ignore observer shutdown errors.
  }
  let gcEntries = 0;
  try {
    const entries = performance.getEntriesByType ? performance.getEntriesByType('gc') : [];
    gcEntries = entries.length;
  } catch (_) {
    gcEntries = 0;
  }
  let heapSpaces = {};
  try {
    for (const space of v8.getHeapSpaceStatistics()) {
      heapSpaces[space.space_name] = space.space_used_size;
    }
  } catch (_) {
    heapSpaces = {};
  }
  const payload = {
    memory_usage: process.memoryUsage(),
    heap_statistics: v8.getHeapStatistics(),
    heap_spaces_used_bytes: heapSpaces,
    gc_entries_from_performance: gcEntries,
    gc_callbacks_count: gcCount,
    gc_callbacks_duration_ms: gcDurationMs,
    node_version: process.version,
    v8_version: process.versions.v8,
  };
  try {
    fs.writeSync(2, 'MEMJS ' + JSON.stringify(payload) + '\n');
  } catch (_) {
    // Ignore reporting failures.
  }
});
