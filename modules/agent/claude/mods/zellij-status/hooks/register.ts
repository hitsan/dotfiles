import type { EngineInterface, Register } from 'claude-code'

import { IDLE, step } from './status'
import type { Signal } from './status'

const NEEDS_USER_NOTIFICATIONS = ['permission_prompt', 'elicitation_dialog', 'agent_needs_input']

let status = IDLE
let queue: Promise<unknown> = Promise.resolve()

// zellij-tab-status is the tab-name API the zellij module puts on PATH; without it
// (or outside zellij) the call fails and is ignored.
// Chained, not awaited: the API calls run in event order without holding up the turn.
// Headless runs (claude -p) inherit the parent's ZELLIJ_PANE_ID, so they must not touch its tab.
function run($: EngineInterface, icon: string) {
  queue = queue
    .then(async () => {
      if (!(await $.session.surfaces()).length) return
      await $.process.run(['zellij-tab-status', icon], { timeoutMs: 5000 })
    })
    .catch(() => undefined)
}

function signal($: EngineInterface, sig: Signal) {
  const r = step(status, sig)
  status = r.status
  if (r.send) run($, r.send)
}

export const register: Register = on => {
  on('turn.start', async ($, e, next) => {
    signal($, { kind: 'turnStart' })
    return next(e)
  })

  on('classic.PermissionRequest', async ($, e, next) => {
    signal($, { kind: 'needsUser', agentId: e.agent_id })
    return next(e)
  })

  on('classic.Notification', async ($, e, next) => {
    if (NEEDS_USER_NOTIFICATIONS.includes(e.notification_type ?? '')) signal($, { kind: 'needsUser', agentId: e.agent_id })
    return next(e)
  })

  on('tool.call', async ($, e, next) => {
    if (e.tool === 'AskUserQuestion') signal($, { kind: 'needsUser', agentId: e.agentId })
    const ran = await next(e)
    signal($, { kind: 'toolDone', agentId: e.agentId })
    return ran
  })

  on('turn.complete', async ($, e, next) => {
    signal($, { kind: 'turnEnd', reason: e.reason, agentId: e.agentId })
    return next(e)
  })

  on('session.end', async ($, e, next) => {
    status = IDLE
    run($, '-')
    return next(e)
  })
}
