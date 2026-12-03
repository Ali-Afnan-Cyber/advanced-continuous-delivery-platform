// Build-time only. Answers GraphQL queries from Saleor's schema file, with no data.
// Lets graphql-codegen and next build run on a runner that cannot reach a real Saleor.
const http = require("http");
const fs = require("fs");
const { buildSchema, graphql } = require("graphql");

const schema = buildSchema(fs.readFileSync("schema.graphql", "utf8"));

http
  .createServer((req, res) => {
    let body = "";
    req.on("data", (c) => (body += c));
    req.on("end", async () => {
      res.setHeader("content-type", "application/json");
      try {
        const { query, variables, operationName } = JSON.parse(body || "{}");
        const result = await graphql({ schema, source: query, variableValues: variables, operationName });
        res.end(JSON.stringify(result));
      } catch (e) {
        res.statusCode = 400;
        res.end(JSON.stringify({ errors: [{ message: String(e) }] }));
      }
    });
  })
  .listen(4010, "127.0.0.1");
