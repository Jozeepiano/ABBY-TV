import { createServer } from "node:http";

export function createApp() {
  return createServer((req, res) => {
    res.setHeader("Content-Type", "application/json; charset=utf-8");
    res.setHeader("Cache-Control", "no-store");

    if (req.method === "GET" && req.url === "/api/health") {
      res.writeHead(200);
      res.end(JSON.stringify({
        success: true,
        service: "ABBY TV API",
        status: "healthy"
      }));
      return;
    }

    res.writeHead(404);
    res.end(JSON.stringify({
      success: false,
      error: {
        code: "NOT_FOUND",
        message: "Route not found"
      }
    }));
  });
}

const isMain = process.argv[1] &&
  new URL(import.meta.url).pathname === new URL(`file://${process.argv[1]}`).pathname;

if (isMain) {
  const port = Number(process.env.PORT || 3000);
  const app = createApp();

  app.listen(port, "0.0.0.0", () => {
    console.log(`ABBY TV API listening on port ${port}`);
  });
}
