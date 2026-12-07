// @ts-nocheck -- OpenCode provides Node and plugin types at runtime.
// OpenCode 2 API only; rewrite rules belong to `rtk rewrite` (RTK >= 0.23.0).
// A missing or older rtk prints nothing, so commands pass through unchanged.

import { execFile } from "node:child_process"

const run = (args: string[]) =>
  new Promise<string>((resolve) => {
    execFile("rtk", args, { encoding: "utf8", timeout: 10_000 }, (error, stdout) => {
      if (error && (error.killed || error.code !== 3)) {
        resolve("")
        return
      }
      resolve((stdout ?? "").trim())
    })
  })

export default {
  id: "rtk",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", async (event) => {
      if (process.env.RTK_DISABLED === "1") return

      const tool = String(event.tool ?? "").toLowerCase()
      if (tool !== "bash" && tool !== "shell") return

      const args = event.input
      if (!args || typeof args !== "object") return

      const command = (args as Record<string, unknown>).command
      if (typeof command !== "string" || !command.trim() || command.startsWith("rtk ")) return

      const rewritten = await run(["rewrite", command])
      if (rewritten && rewritten !== command) {
        event.input = {...(args as Record<string, unknown>), command: rewritten}
      }
    })
  },
}
