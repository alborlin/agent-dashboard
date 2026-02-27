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
  apiKeys: {
    emby: '',
    embyUser: '',
    sonarr: '',
    sonarrAnime: '',
    radarr: '',
    jellyseerr: '',
  },

  // ── Tabs ──────────────────────────────────────────────────
  // Only tabs listed here will be rendered, in this order.
  // The 'collab' tab is always appended at the far right.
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

    // ── Media Tab ───────────────────────────────────────────
    {
      id: 'media',
      label: 'Media',
      hero: {
        accent: 'MEDIA',
        title: 'SERVER',
        subtitle: 'Streaming & Downloads',
      },
      services: [
        // { name: 'Emby',       url: 'http://10.0.0.10:8096', port: 8096 },
        // { name: 'Sonarr',     url: 'http://10.0.0.10:8989', port: 8989 },
        // { name: 'Radarr',     url: 'http://10.0.0.10:7878', port: 7878 },
      ],
      animeServices: [
        // { name: 'Jellyfin',   url: 'http://10.0.0.10:8097', port: 8097 },
      ],
      terminal: { url: '' },
    },

    // ── Matrix Tab ──────────────────────────────────────────
    {
      id: 'matrix',
      label: 'Matrix',
      hero: {
        accent: 'MATRIX',
        title: 'SERVER',
        subtitle: 'Synapse — Element — Federation',
      },
      services: [
        // { name: 'Element Web', url: 'https://chat.example.com', port: 443 },
        // { name: 'Synapse',     url: 'https://matrix.example.com', port: 443 },
      ],
      fqdns: [
        // 'chat.example.com',
        // 'matrix.example.com',
      ],
      terminal: { url: '' },
    },

    // ── Proxmox Tab ─────────────────────────────────────────
    {
      id: 'proxmox',
      label: 'Proxmox',
      hero: {
        accent: 'PROX',
        title: 'MOX',
        subtitle: 'Hypervisor — Your specs here',
      },
    },

    // ── Custom Stats Tabs ───────────────────────────────────
    // You can add tabs for game servers, custom apps, etc.
    // {
    //   id: 'gameserver',
    //   label: 'Game Server',
    //   hero: {
    //     accent: 'GAME',
    //     title: 'SERVER',
    //     subtitle: 'Minecraft / Valheim / etc.',
    //   },
    //   terminal: { url: '' },
    // },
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
