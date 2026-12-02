/* global axios */
import ApiClient from './ApiClient';

class InboxManualMembers extends ApiClient {
  constructor() {
    super('inbox_manual_members', { accountScoped: true });
  }

  create({ inboxId, userIds }) {
    return axios.post(this.url, {
      inbox_id: inboxId,
      user_ids: userIds,
    });
  }

  delete({ inboxId, userIds }) {
    return axios.delete(this.url, {
      params: {
        inbox_id: inboxId,
        user_ids: userIds,
      },
    });
  }
}

export default new InboxManualMembers();
