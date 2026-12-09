import { createServer } from "node:http";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

export function createApp() {
  return createServer((req, res) => {
    res.setHeader("Content-Type", "application/json; charset=utf-8");
    res.setHeader("Cache-Control", "no-store");

    if (req.method === "GET" && req.url === "/api/health") {
      res.writeHead(200);
      res.end(JSON.stringify({
        success: true,
        service: "ESPOIR TV API",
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
  import.meta.url === pathToFileURL(resolve(process.argv[1])).href;

if (isMain) {
  const port = Number(process.env.PORT || 3000);
  const app = createApp();

  app.listen(port, "0.0.0.0", () => {
    console.log(`ESPOIR TV API listening on port ${port}`);
  });
}
