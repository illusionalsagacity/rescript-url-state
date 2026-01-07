/// <reference types="vitest" />
import path from "node:path";
import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: [path.resolve("__tests__", "*_test.res.js")],
    environment: "jsdom",
    server: {
      deps: {
        fallbackCJS: true,
      },
    },
    reporters: ["default"],
    // outputFile: {
    //   junit: path.resolve("test-results", "junit.xml"),
    // },
    deps: {
      optimizer: {
        ssr: {
          enabled: true,
        },
        web: {
          enabled: true,
        },
      },
    },
  },
});
