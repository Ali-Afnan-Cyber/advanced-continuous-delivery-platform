// Build-time mock of the Saleor API. Serves introspection from schema.graphql.
// Introspection is answered with deprecated args and input fields included,
// because upstream queries still use deprecated `filter` and codegen would
// otherwise see deprecated-only input types as empty.
const fs = require("fs");
const http = require("http");
const { buildSchema, graphql, getIntrospectionQuery } = require("graphql");

const schema = buildSchema(fs.readFileSync("schema.graphql", "utf8"));
const FULL_INTROSPECTION = getIntrospectionQuery({
  descriptions: true,
  inputValueDeprecation: true,
});

http
  .createServer((req, res) => {
    let body = "";
    req.on("data", (c) => (body += c));
    req.on("end", async () => {
      let payload = {};
      try {
        payload = JSON.parse(body || "{}");
      } catch (_) {}
      const q = payload.query || "";
      const source = q.includes("__schema") ? FULL_INTROSPECTION : q;
      const result = await graphql({
        schema,
        source,
        variableValues: payload.variables,
        operationName: q.includes("__schema") ? undefined : payload.operationName,
      });
      res.setHeader("content-type", "application/json");
      res.end(JSON.stringify(result));
    });
  })
  .listen(4010, "127.0.0.1");
