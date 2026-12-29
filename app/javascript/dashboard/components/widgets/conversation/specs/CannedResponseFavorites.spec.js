import { flushPromises, mount } from '@vue/test-utils';
import { ref } from 'vue';
import { createStore } from 'vuex';
import VueDOMPurifyHTML from 'vue-dompurify-html';
import { domPurifyConfig } from 'shared/helpers/HTMLSanitizer';
import { useAlert } from 'dashboard/composables';
import CannedResponseFavoritesAPI from 'dashboard/api/cannedResponseFavorites';
import cannedResponseModule from 'dashboard/store/modules/cannedResponse';
import CannedResponse from '../CannedResponse.vue';

vi.mock('dashboard/composables', async importOriginal => ({
  ...(await importOriginal()),
  useAlert: vi.fn(),
}));

vi.mock('dashboard/api/cannedResponseFavorites', () => ({
  default: { getCount: vi.fn(), favorite: vi.fn(), unfavorite: vi.fn() },
}));

const LIMIT = 15;
const favoritedAt = minute => `2026-12-26T10:0${minute}:00.000Z`;
const countOf = count => ({ data: { count, limit: LIMIT } });
const responseOf = (id, shortCode, attributes = {}) => ({
  id,
  short_code: shortCode,
  content: `Content of ${shortCode}`,
  ...attributes,
});

const mountPicker = async ({
  responses = [responseOf(1, 'greet')],
  fetchingList = false,
} = {}) => {
  const store = createStore({
    modules: {
      cannedResponse: {
        ...cannedResponseModule,
        state: () => ({ records: [...responses], uiFlags: { fetchingList } }),
        actions: { getCannedResponse: () => {} },
      },
    },
    getters: { 'accounts/isRTL': () => false },
  });

  const wrapper = mount(CannedResponse, {
    global: {
      plugins: [store, [VueDOMPurifyHTML, domPurifyConfig]],
      provide: { attachmentChannel: ref(null) },
      stubs: { teleport: true },
    },
  });
  await flushPromises();
  return wrapper;
};

const options = wrapper => wrapper.findAll('li[role="option"]');
const starOf = (wrapper, shortCode) =>
  options(wrapper)
    .find(option => option.text().includes(`/${shortCode}`))
    .find('button');
const clickStar = async (wrapper, shortCode) => {
  await starOf(wrapper, shortCode).trigger('click');
  await flushPromises();
};
const rows = wrapper => wrapper.findAll('li').map(node => node.text());

describe('CannedResponse favorites', () => {
  beforeEach(() => {
    useAlert.mockClear();
    CannedResponseFavoritesAPI.getCount
      .mockReset()
      .mockResolvedValue(countOf(0));
    CannedResponseFavoritesAPI.favorite
      .mockReset()
      .mockResolvedValue(countOf(1));
    CannedResponseFavoritesAPI.unfavorite
      .mockReset()
      .mockResolvedValue(countOf(0));
  });

  it('lists the favorites first, in the order they were added', async () => {
    const wrapper = await mountPicker({
      responses: [
        responseOf(1, 'shared'),
        responseOf(2, 'mine', { visibility: 'personal' }),
        responseOf(3, 'newer', { favorited_at: favoritedAt(5) }),
        responseOf(4, 'older', { favorited_at: favoritedAt(1) }),
      ],
    });

    expect(rows(wrapper)).toEqual([
      'CANNED_MGMT.PICKER.FAVORITES',
      expect.stringContaining('/older'),
      expect.stringContaining('/newer'),
      'CANNED_MGMT.TABS.PERSONAL',
      expect.stringContaining('/mine'),
      'CANNED_MGMT.TABS.SHARED',
      expect.stringContaining('/shared'),
    ]);
  });

  describe('when a star is clicked', () => {
    const responses = [
      responseOf(1, 'first'),
      responseOf(2, 'second'),
      responseOf(3, 'third'),
    ];

    it('adds the response to the favorites', async () => {
      const wrapper = await mountPicker({ responses });

      await clickStar(wrapper, 'third');

      expect(CannedResponseFavoritesAPI.favorite).toHaveBeenCalledWith(3);
    });

    it('moves the response to the top', async () => {
      const wrapper = await mountPicker({ responses });

      await clickStar(wrapper, 'third');

      expect(rows(wrapper).slice(0, 2)).toEqual([
        'CANNED_MGMT.PICKER.FAVORITES',
        expect.stringContaining('/third'),
      ]);
    });

    it('keeps the selected row in place', async () => {
      const wrapper = await mountPicker({ responses });
      await options(wrapper)[2].trigger('mousemove');

      await clickStar(wrapper, 'third');

      expect(
        wrapper.find('li[aria-selected="true"]').attributes('data-index')
      ).toBe('2');
    });

    it('does not insert the response', async () => {
      const wrapper = await mountPicker({ responses });

      await clickStar(wrapper, 'third');

      expect(wrapper.emitted('replace')).toBeUndefined();
    });
  });

  describe('when the star of a favorite is clicked', () => {
    it('removes the response from the favorites', async () => {
      const wrapper = await mountPicker({
        responses: [responseOf(1, 'greet', { favorited_at: favoritedAt(1) })],
      });

      await clickStar(wrapper, 'greet');

      expect(CannedResponseFavoritesAPI.unfavorite).toHaveBeenCalledWith(1);
    });
  });

  describe('when the request fails', () => {
    beforeEach(() => {
      const error = Object.assign(new Error('Request failed'), {
        response: { data: { message: 'Limit reached' } },
      });
      CannedResponseFavoritesAPI.favorite.mockRejectedValue(error);
    });

    it('shows the server message', async () => {
      const wrapper = await mountPicker();

      await clickStar(wrapper, 'greet');

      expect(useAlert).toHaveBeenCalledWith('Limit reached');
    });

    it('puts the star back', async () => {
      const wrapper = await mountPicker();

      await clickStar(wrapper, 'greet');

      expect(starOf(wrapper, 'greet').attributes('aria-pressed')).toBe('false');
    });
  });

  describe('when the limit is reached across inboxes', () => {
    beforeEach(() => {
      CannedResponseFavoritesAPI.getCount.mockResolvedValue(countOf(LIMIT));
    });

    it('leaves the other stars inactive', async () => {
      const wrapper = await mountPicker();

      await clickStar(wrapper, 'greet');

      expect(CannedResponseFavoritesAPI.favorite).not.toHaveBeenCalled();
    });

    it('explains why the star is inactive', async () => {
      const wrapper = await mountPicker();

      expect(starOf(wrapper, 'greet').attributes('title')).toBe(
        'CANNED_MGMT.PICKER.FAVORITE_LIMIT'
      );
    });

    it('still lets a favorite be removed', async () => {
      const wrapper = await mountPicker({
        responses: [responseOf(1, 'greet', { favorited_at: favoritedAt(1) })],
      });

      await clickStar(wrapper, 'greet');

      expect(CannedResponseFavoritesAPI.unfavorite).toHaveBeenCalledWith(1);
    });
  });

  describe('while a star is being saved', () => {
    it('leaves the stars inactive', async () => {
      CannedResponseFavoritesAPI.favorite.mockReturnValue(
        new Promise(() => {})
      );
      const wrapper = await mountPicker({
        responses: [responseOf(1, 'first'), responseOf(2, 'second')],
      });

      await clickStar(wrapper, 'first');
      await clickStar(wrapper, 'second');

      expect(CannedResponseFavoritesAPI.favorite).toHaveBeenCalledTimes(1);
    });
  });

  describe('while the list is loading', () => {
    it('leaves the stars inactive', async () => {
      const wrapper = await mountPicker({ fetchingList: true });

      await clickStar(wrapper, 'greet');

      expect(CannedResponseFavoritesAPI.favorite).not.toHaveBeenCalled();
    });
  });

  describe('without favorites', () => {
    it('shows how to pin one', async () => {
      const wrapper = await mountPicker();

      expect(wrapper.text()).toContain('CANNED_MGMT.PICKER.FAVORITES_HINT');
    });
  });

  describe('with a favorite', () => {
    it('hides the hint', async () => {
      const wrapper = await mountPicker({
        responses: [responseOf(1, 'greet', { favorited_at: favoritedAt(1) })],
      });

      expect(wrapper.text()).not.toContain('CANNED_MGMT.PICKER.FAVORITES_HINT');
    });
  });
});
