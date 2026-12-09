import test from "node:test";
import assert from "node:assert/strict";
import { createApp } from "./server.js";

test("GET /api/health returns healthy JSON", async () => {
  const app = createApp();
  await new Promise((resolve) => app.listen(0, "127.0.0.1", resolve));
  const address = app.address();

  try {
    const response = await fetch(`http://127.0.0.1:${address.port}/api/health`);
    const body = await response.json();

    assert.equal(response.status, 200);
    assert.equal(body.success, true);
    assert.equal(body.service, "ESPOIR TV API");
    assert.equal(body.status, "healthy");
  } finally {
    await new Promise((resolve, reject) =>
      app.close((error) => error ? reject(error) : resolve())
    );
  }
});

test("unknown routes return JSON 404", async () => {
  const app = createApp();
  await new Promise((resolve) => app.listen(0, "127.0.0.1", resolve));
  const address = app.address();

  try {
    const response = await fetch(`http://127.0.0.1:${address.port}/not-found`);
    const body = await response.json();

    assert.equal(response.status, 404);
    assert.equal(body.success, false);
    assert.equal(body.error.code, "NOT_FOUND");
  } finally {
    await new Promise((resolve, reject) =>
      app.close((error) => error ? reject(error) : resolve())
    );
  }
});
