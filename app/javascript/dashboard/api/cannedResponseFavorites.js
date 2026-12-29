/* global axios */
import ApiClient from './ApiClient';

class CannedResponseFavoritesAPI extends ApiClient {
  constructor() {
    super('canned_responses', { accountScoped: true });
  }

  // How many responses the agent favorited across all inboxes, with the limit
  getCount() {
    return axios.get(`${this.baseUrl()}/canned_response_favorites`);
  }

  favorite(id) {
    return axios.post(`${this.url}/${id}/favorite`);
  }

  unfavorite(id) {
    return axios.delete(`${this.url}/${id}/favorite`);
  }
}

export default new CannedResponseFavoritesAPI();
