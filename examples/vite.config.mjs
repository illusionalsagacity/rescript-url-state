import { defineConfig } from "vite";
import path from "path";

export default defineConfig({
  root: path.resolve(__dirname),
  resolve: {
    alias: {
      // Allow importing from src without building first
      "rescript-url-state": path.resolve(__dirname, "../src"),
    },
  },
  server: {
    port: 3000,
    open: true,
  },
});
