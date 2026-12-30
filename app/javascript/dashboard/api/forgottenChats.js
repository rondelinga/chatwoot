/* global axios */
import ApiClient from './ApiClient';

class ForgottenChatsAPI extends ApiClient {
  constructor() {
    super('forgotten_chats', { accountScoped: true });
  }

  updateSettings(settings) {
    return axios.patch(this.url, settings);
  }
}

export default new ForgottenChatsAPI();
