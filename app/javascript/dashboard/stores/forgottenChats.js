import { defineStore } from 'pinia';
import ForgottenChatsAPI from 'dashboard/api/forgottenChats';

export const FORGOTTEN_LEVEL = {
  WARNING: 'warning',
  CRITICAL: 'critical',
};

const SECONDS_IN_MINUTE = 60;
const nowInSeconds = () => Date.now() / 1000;

let latestRequest = 0;

export const useForgottenChatsStore = defineStore('forgottenChats', {
  state: () => ({
    isLoaded: false,
    settings: { enabled: false },
    // The agent's open chats by id, with the server time each one is waiting since
    chats: {},
    // Difference between the server and the browser clock
    clockOffset: 0,
    now: nowInSeconds(),
  }),

  getters: {
    getWaitingSeconds: state => id => {
      const chat = state.chats[id];
      return chat ? Math.max(0, Math.floor(state.now - chat.since)) : 0;
    },

    getLevel() {
      return id => {
        if (!this.settings.enabled || !this.chats[id]) return null;

        const waitingMinutes = this.getWaitingSeconds(id) / SECONDS_IN_MINUTE;
        if (waitingMinutes >= this.settings.critical_after) {
          return FORGOTTEN_LEVEL.CRITICAL;
        }
        if (waitingMinutes >= this.settings.warning_after) {
          return FORGOTTEN_LEVEL.WARNING;
        }
        return null;
      };
    },

    // Chats with a silent customer are only highlighted
    forgottenCount() {
      return Object.values(this.chats).filter(
        ({ id, reason }) => reason === 'awaiting_reply' && this.getLevel(id)
      ).length;
    },
  },

  actions: {
    tick() {
      this.now = nowInSeconds() + this.clockOffset;
    },

    apply({ settings, server_time: serverTime, conversations }) {
      this.isLoaded = true;
      this.settings = settings;
      this.clockOffset = serverTime - nowInSeconds();
      this.chats = Object.fromEntries(
        conversations.map(chat => [chat.id, chat])
      );
      this.tick();
    },

    async fetch() {
      latestRequest += 1;
      const request = latestRequest;
      const { data } = await ForgottenChatsAPI.get();
      // A newer request or another account has made this response outdated
      if (request === latestRequest) this.apply(data);
    },

    async updateSettings(settings) {
      await ForgottenChatsAPI.updateSettings(settings);
      await this.fetch();
    },

    clear() {
      latestRequest += 1;
      this.$reset();
    },
  },
});
