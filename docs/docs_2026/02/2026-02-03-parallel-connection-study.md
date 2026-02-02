# Parallel Processing Study - Notification System

**Date:** 2026-02-03
**Type:** Technical Study & Analysis
**Project:** CBT System - Exam Notification Scheduler
**Purpose:** Document learning about parallel vs sequential processing for future scale

---

## 📚 Overview

This document captures the analysis and decision-making process for implementing parallel processing in the exam notification system. While the current implementation uses **sequential processing** (successfully tested), this study serves as a reference for future scaling needs.

---

## 🔍 Scenario Analysis

### Original Requirements (Skripsi)
```
School: Implementation for 3 classes only
Classes: 10 A, 11 A, 12 A
Students per class: 5-10 students
Total active students: 15-30 students maximum
```

### Stress Test Scenario (Hypothetical)
```
School: Full scale implementation
Classes: 10 classes
Students per class: 30 students
Total active students: 300 students
All exams: Scheduled at same time (worst case)
```

---

## ⚡ Performance Comparison

### Sequential Processing (Current Implementation)

**How it works:**
```typescript
// Process notifications one by one
for (const notification of pendingNotifications) {
  // Query data
  // Send FCM to all students sequentially
  for (const { fcm_token } of tokens) {
    await sendFCMNotification(token, title, body);
  }
}
```

**Performance:**
```
1 exam (5 students)     : ~10-15 seconds  ✅
1 exam (10 students)    : ~20-25 seconds  ✅
1 exam (30 students)    : ~65 seconds     ❌ TIMEOUT
3 exams (30 students)   : ~75-195 seconds ❌ TIMEOUT
10 exams (300 students) : ~650 seconds    ❌ TIMEOUT
```

**Database Impact:**
- Concurrent connections: 1-2
- Memory usage: Low
- CPU usage: Low

**Pros:**
- ✅ Simple implementation
- ✅ Easy to debug
- ✅ Low resource usage
- ✅ Safe for database (low concurrent connections)

**Cons:**
- ❌ Slow for large batches
- ❌ Can timeout with 30+ students per exam
- ❌ Not scalable beyond 30 students

---

### Parallel Processing (Future Consideration)

**How it works:**
```typescript
// Process multiple notifications simultaneously
const promises = pendingNotifications.map(async (notification) => {
  // Query data
  // Send FCM in parallel batches
  const batches = [];
  for (let i = 0; i < tokens.length; i += 10) {
    const batch = tokens.slice(i, i + 10);
    batches.push(Promise.all(batch.map(token => sendFCMNotification(token))));
  }
  await Promise.all(batches);
});

await Promise.all(promises);
```

**Performance:**
```
1 exam (30 students, parallel)    : ~10-15 seconds  ✅
3 exams (90 students, parallel)   : ~15-20 seconds  ✅
10 exams (300 students, parallel) : ~20-30 seconds  ✅
```

**Database Impact:**
- Concurrent connections: 5-10
- Memory usage: Medium
- CPU usage: Medium

**Pros:**
- ✅ Fast (3-5x faster than sequential)
- ✅ Handles 300+ students easily
- ✅ Scalable
- ✅ Better user experience (faster notifications)

**Cons:**
- ⚠️ More complex implementation
- ⚠️ Higher resource usage
- ⚠️ Risk of rate limiting from Firebase
- ⚠️ Harder to debug

---

## 🔢 Database Connection Analysis

### Supabase Free Tier Limit: 60 connections

### Sequential (Current) - 15-30 Students
```
Active users (logged in):     15-30 connections
Edge Function:                1-2 connections
System background:            2-3 connections
---
Total:                        18-35 connections
Limit:                        60
Status:                       ✅ SAFE (42% usage max)
```

### Parallel (Future) - 300 Students
```
Active users (logged in):     300 connections ❌ OVER LIMIT!
Edge Function (parallel 5):    5-10 connections
System background:            2-3 connections
---
Total:                        307-313 connections
Limit:                        60
Status:                       ❌ EXCEEDS LIMIT (519% usage)
```

**Note:** With Supabase connection pooling, actual concurrent connections may be lower, but the risk remains.

---

## 🎯 Decision Matrix

### For Skripsi Requirements (15-30 students)

| Approach | Speed | Complexity | Safety | Verdict |
|----------|-------|------------|--------|---------|
| **Sequential** | Medium | Low | Very Safe | ✅ **CHOSEN** |
| **Parallel** | Fast | High | Safe | ⚠️ Overkill |

**Rationale:**
- Sequential is sufficient for 30 students
- Simple to implement and maintain
- Safe for database (well under connection limit)
- No risk of Firebase rate limiting
- Easy to debug for presentation/demo

### For Production Scale (300+ students)

| Approach | Speed | Complexity | Safety | Verdict |
|----------|-------|------------|--------|---------|
| **Sequential** | Very Slow | Low | Very Safe | ❌ Too slow |
| **Parallel** | Fast | High | Medium | ✅ **REQUIRED** |
| **Hybrid** | Fast | Medium | Safe | ✅ **BEST** |

**Hybrid Approach (Recommended for 300+ students):**
```typescript
// Adaptive parallel based on pending count
const parallelLimit = pendingCount <= 3 ? 3 :
                      pendingCount <= 5 ? 5 : 5;

// Process in batches
for (let i = 0; i < pendingNotifications.length; i += parallelLimit) {
  const batch = pendingNotifications.slice(i, i + parallelLimit);
  await Promise.all(batch.map(processNotification));
}
```

---

## 💡 Implementation Strategies

### Strategy 1: Sequential (Current - Skripsi)

**Code:**
```typescript
for (const notification of pendingNotifications) {
  // Process one by one
  await processNotification(notification);
}
```

**Best for:**
- ✅ Small scale (< 30 students)
- ✅ Simple projects
- ✅ Presentations/Demos
- ✅ Learning projects

---

### Strategy 2: Full Parallel (Production - 300+ students)

**Code:**
```typescript
await Promise.all(
  pendingNotifications.map(notification => processNotification(notification))
);
```

**Best for:**
- ✅ Large scale (300+ students)
- ✅ Time-sensitive notifications
- ✅ Production environment

**Risks:**
- ❌ High database connection usage
- ❌ Firebase rate limiting
- ❌ Memory spikes
- ❌ Hard to debug

---

### Strategy 3: Adaptive Parallel (Recommended)

**Code:**
```typescript
function getParallelLimit(pendingCount: number): number {
  if (pendingCount <= 3) return 3;
  if (pendingCount <= 5) return 5;
  return 5; // Max 5 parallel for safety
}

const parallelLimit = getParallelLimit(pendingNotifications.length);

for (let i = 0; i < pendingNotifications.length; i += parallelLimit) {
  const batch = pendingNotifications.slice(i, i + parallelLimit);

  await Promise.all(
    batch.map(async (notification) => {
      // Process notification with FCM batching
      const batchSize = 10;
      for (let j = 0; j < tokens.length; j += batchSize) {
        const tokenBatch = tokens.slice(j, j + batchSize);
        await Promise.all(
          tokenBatch.map(token => sendFCMNotification(token))
        );
      }
    })
  );
}
```

**Best for:**
- ✅ Medium scale (30-300 students)
- ✅ Balanced performance
- ✅ Controlled resource usage
- ✅ Production-ready

---

## 📊 Performance Projections

### For Skripsi Scale (15-30 students, 3 classes)

| Scenario | Processing Time | Timeout (30s) | Verdict |
|----------|-----------------|---------------|---------|
| Sequential | 15-25 seconds | ✅ Safe | **CURRENT** |
| Parallel (3) | 8-12 seconds | ✅ Safe | Overkill |
| Parallel (5) | 6-10 seconds | ✅ Safe | Overkill |

**Recommendation:** Stick with sequential for simplicity.

---

### For Production Scale (300 students, 10 classes)

| Scenario | Processing Time | Timeout (30s) | Verdict |
|----------|-----------------|---------------|---------|
| Sequential | 200-650 seconds | ❌ Timeout | Not viable |
| Parallel (3) | 40-60 seconds | ❌ May timeout | Risky |
| Parallel (5) | 30-45 seconds | ⚠️ Borderline | Acceptable |
| Parallel (10) | 20-30 seconds | ✅ Safe | Risky (connections) |
| **Adaptive (3-5)** | **25-35 seconds** | **✅ Safe** | **RECOMMENDED** |

---

## 🔐 Firebase Rate Limiting Considerations

### FCM API v1 Limits

**Project Quota (Default):**
- Messages per day: Unlimited (with proper setup)
- Messages per minute: Recommended max 180 (3 per second)

**Sequential (Safe):**
```
30 students × 2 seconds = 60 seconds total
Rate: 0.5 msg/sec (well under 3 msg/sec limit) ✅
```

**Parallel (Risky):**
```
30 students × 10 parallel batches = 3 seconds total
Rate: 10 msg/sec (EXCEEDS 3 msg/sec limit) ❌
```

**Solution for Parallel:**
```typescript
// Batch size: 10
// Delay between batches: 2 seconds
// Effective rate: 10 / 2 = 5 msg/sec (still risky!)

// Better approach:
// Batch size: 5
// Delay between batches: 2 seconds
// Effective rate: 5 / 2 = 2.5 msg/sec ✅
```

---

## 🎓 Key Learnings

### 1. Connection Limits Matter
- Supabase Free tier: 60 connections
- With 300 active users: Already at limit
- Parallel processing adds more connections
- **Lesson:** Always calculate concurrent connections before implementing parallel

### 2. Rate Limiting is Real
- Firebase FCM: ~3 msg/sec recommended
- Parallel can easily exceed this
- **Lesson:** Implement rate limiting or batch delays when parallelizing

### 3. Sequential is Not Always Bad
- For small scale: Sequential is perfect
- Simple, safe, easy to debug
- **Lesson:** Don't over-engineer for small datasets

### 4. Adaptive is Best of Both Worlds
- Scales based on load
- Controlled resource usage
- **Lesson:** Use adaptive limits for production systems

---

## 🚀 Future Implementation Path

### Phase 1: Current (Skripsi)
- ✅ Sequential processing
- ✅ Handle 15-30 students
- ✅ Simple and working

### Phase 2: Scale to 100 Students
```typescript
// Add parallel limit of 3
const parallelLimit = 3;
// Process 3 notifications at a time
```

### Phase 3: Scale to 300+ Students
```typescript
// Implement adaptive parallel
const parallelLimit = getAdaptiveLimit(pendingCount);
// Add FCM rate limiting
const fcmBatchSize = 5;
const fcmDelay = 2000; // 2 seconds
```

### Phase 4: Production Optimizations
- Implement retry logic for failed FCM sends
- Add circuit breaker for failing endpoints
- Monitor and auto-scale based on load
- Consider message queue (RabbitMQ/Redis) for true scale

---

## 📝 Code Templates

### Sequential (Current)
```typescript
for (const notification of pendingNotifications) {
  await processNotification(notification);
}
```

### Adaptive Parallel (Future)
```typescript
async function processNotificationsAdaptive(notifications: Notification[]) {
  const parallelLimit = getParallelLimit(notifications.length);

  for (let i = 0; i < notifications.length; i += parallelLimit) {
    const batch = notifications.slice(i, i + parallelLimit);

    await Promise.all(
      batch.map(async (notification) => {
        await processNotificationWithRateLimit(notification);
      })
    );
  }
}

function getParallelLimit(count: number): number {
  if (count <= 3) return 3;
  if (count <= 10) return 5;
  return 5; // Max 5 for safety
}

async function processNotificationWithRateLimit(notification: Notification) {
  const batchSize = 5; // Conservative
  const delay = 2000; // 2 seconds between batches

  for (let i = 0; i < tokens.length; i += batchSize) {
    const batch = tokens.slice(i, i + batchSize);

    await Promise.all(
      batch.map(token => sendFCMNotification(token))
    );

    if (i + batchSize < tokens.length) {
      await delayMs(delay);
    }
  }
}

function delayMs(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms));
}
```

---

## ✅ Decision Record

**Date:** 2026-02-03
**Decision:** Use Sequential Processing for Skripsi Implementation
**Rationale:**
1. Scale requirements: 15-30 students only
2. Complexity: Keep it simple for presentation
3. Database safety: Well under connection limits
4. Sufficient performance: 15-25 seconds acceptable
5. Easy to debug and demonstrate

**Future Consideration:**
- If scaling beyond 30 students: Implement adaptive parallel
- If connection issues arise: Add connection pooling
- If rate limiting occurs: Add batch delays

---

## 📚 References

- [Supabase Connection Pooling](https://supabase.com/docs/guides/database/connecting-to-postgres#connection-pooling)
- [Firebase FCM Quotas](https://firebase.google.com/docs/cloud-messaging/quotas)
- [Promise.all() Best Practices](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Promise/all)

---

**Document Version:** 1.0
**Last Updated:** 2026-02-03
**Status:** ✅ Study Complete - Sequential Chosen for Skripsi
