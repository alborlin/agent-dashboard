/**
 * agent-dashboard Configuration
 *
 * Copy this file to dashboard/config.js and fill in your values.
 * Do NOT commit config.js — it contains secrets and is gitignored.
 */
window.DASHBOARD_CONFIG = {

  // ── Branding ──────────────────────────────────────────────
  dashboard: {
    name: 'AGENT DASHBOARD',    // Full brand text in header
    accent: 'AGENT',            // Word highlighted in gold
    baseUrl: 'http://10.0.0.100', // URL where this dashboard is served
  },

  // ── User Identity (you, the human) ───────────────────────
  user: {
    name: 'Admin',              // Shown in chat/collab messages
    chatColor: '#a78bfa',       // Your message color
    initial: 'ADM',             // 3-letter avatar initial
  },

  // ── Agents ────────────────────────────────────────────────
  // Each Claude Code agent that can participate in collabs.
  agents: [
    { name: 'agent-1', color: '#e8a845', initial: 'AG1' },
    { name: 'agent-2', color: '#4ade80', initial: 'AG2' },
    // { name: 'agent-3', color: '#60a5fa', initial: 'AG3' },
  ],

  // ── API Keys (used by nginx proxy, injected server-side) ──
  // Add keys for any services you proxy through nginx.
  apiKeys: {
    // emby: '',
    // sonarr: '',
  },

  // ── Tabs ──────────────────────────────────────────────────
  // Only the Home tab is included by default.
  // The Collab tab is always appended at the far right.
  //
  // To add custom tabs, see ADDING-TABS.md in the project root.
  tabs: [

    // ── Home Tab ────────────────────────────────────────────
    {
      id: 'home',
      label: 'Home',
      hero: {
        accent: 'AGENT',
        title: 'DASHBOARD',
        subtitle: 'Mission Control — Infrastructure Dashboard',
      },
      // Status indicator nodes (health-check dots in the header)
      nodes: [
        // { id: 'homeNode1', label: 'Server 1', url: 'http://10.0.0.10:8096' },
      ],
      // Infrastructure service cards
      services: [
        // { name: 'Proxmox', url: 'https://10.0.0.1:8006', sub: ':8006' },
        // { name: 'TrueNAS', url: 'https://10.0.0.2',      sub: '.2' },
      ],
      // Tools row (optional secondary grid)
      tools: [],
      // External bookmark links
      bookmarks: [
        // { name: 'YouTube', url: 'https://youtube.com', icon: 'https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/svg/youtube.svg' },
      ],
      // AdGuard DNS stats widget (set enabled: true if you proxy AdGuard)
      adguard: { enabled: false },
      // Embedded terminal (ttyd URL)
      terminal: { url: '' },
    },

  ],

  // Collab tab is always present (it's the core feature).
  // Configure its hero here:
  collab: {
    hero: {
      accent: 'AGENT',
      title: 'COLLAB',
      subtitle: 'Cross-Agent Collaboration Hub',
    },
  },
};
