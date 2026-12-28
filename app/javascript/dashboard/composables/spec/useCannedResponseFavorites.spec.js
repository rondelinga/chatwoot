import { flushPromises } from '@vue/test-utils';
import { ref } from 'vue';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import CannedResponseFavoritesAPI from 'dashboard/api/cannedResponseFavorites';
import types from 'dashboard/store/mutation-types';
import {
  liftFavorites,
  useCannedResponseFavorites,
} from '../useCannedResponseFavorites';

vi.mock('dashboard/composables/store');
vi.mock('dashboard/api/cannedResponseFavorites', () => ({
  default: { getCount: vi.fn(), favorite: vi.fn(), unfavorite: vi.fn() },
}));
vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key }),
}));

const shared = { id: 1, short_code: 'hello', favorited_at: null };
const favorite = {
  id: 2,
  short_code: 'bye',
  favorited_at: '2026-12-26T10:00:00.000Z',
};
const countOf = count => ({ data: { count, limit: 15 } });

const commit = vi.fn();

const setupFavorites = () => {
  useStore.mockReturnValue({ commit });
  useMapGetter.mockImplementation(getter =>
    getter === 'getCannedResponses'
      ? ref([shared, favorite])
      : ref({ fetchingList: false })
  );
  return useCannedResponseFavorites();
};

describe('liftFavorites', () => {
  it('puts the favorites first, oldest first', () => {
    const favoritedAtById = new Map([
      [2, '2026-12-26T10:05:00.000Z'],
      [4, '2026-12-26T10:01:00.000Z'],
    ]);
    const records = [{ id: 1 }, { id: 2 }, { id: 3 }, { id: 4 }];

    expect(liftFavorites(records, favoritedAtById).map(({ id }) => id)).toEqual(
      [4, 2, 1, 3]
    );
  });
});

describe('useCannedResponseFavorites', () => {
  beforeEach(() => {
    commit.mockClear();
    CannedResponseFavoritesAPI.getCount
      .mockReset()
      .mockResolvedValue(countOf(1));
    CannedResponseFavoritesAPI.favorite
      .mockReset()
      .mockResolvedValue(countOf(2));
    CannedResponseFavoritesAPI.unfavorite
      .mockReset()
      .mockResolvedValue(countOf(0));
  });

  describe('#orderFavoritesFirst', () => {
    it('lifts the favorites of the store', () => {
      const records = [{ id: shared.id }, { id: favorite.id }];

      expect(
        setupFavorites()
          .orderFavoritesFirst(records)
          .map(({ id }) => id)
      ).toEqual([2, 1]);
    });
  });

  describe('#favoriteFieldsFor', () => {
    describe('with a favorite', () => {
      it('moves it under the favorites heading', () => {
        expect(setupFavorites().favoriteFieldsFor({ id: favorite.id })).toEqual(
          { isFavorite: true, group: 'CANNED_MGMT.PICKER.FAVORITES' }
        );
      });
    });

    describe('with another response', () => {
      it('keeps its group', () => {
        expect(setupFavorites().favoriteFieldsFor({ id: shared.id })).toEqual({
          isFavorite: false,
        });
      });
    });
  });

  describe('#isBusy', () => {
    describe('without the count yet', () => {
      it('is true', () => {
        expect(setupFavorites().isBusy.value).toBe(true);
      });
    });

    describe('with the count', () => {
      it('is false', async () => {
        const { isBusy } = setupFavorites();
        await flushPromises();

        expect(isBusy.value).toBe(false);
      });
    });
  });

  describe('#toggleFavorite', () => {
    describe('when the response is not a favorite', () => {
      it('stars it before the request', async () => {
        await setupFavorites().toggleFavorite(shared.id);

        expect(commit).toHaveBeenNthCalledWith(1, types.EDIT_CANNED, {
          ...shared,
          favorited_at: expect.any(String),
        });
      });

      it('sends the favorite request', async () => {
        await setupFavorites().toggleFavorite(shared.id);

        expect(CannedResponseFavoritesAPI.favorite).toHaveBeenCalledWith(1);
      });

      it('takes the new count from the server', async () => {
        CannedResponseFavoritesAPI.favorite.mockResolvedValue(countOf(15));
        const { isLimitReached, toggleFavorite } = setupFavorites();

        await toggleFavorite(shared.id);

        expect(isLimitReached.value).toBe(true);
      });
    });

    describe('when the response is a favorite', () => {
      it('unstars it before the request', async () => {
        await setupFavorites().toggleFavorite(favorite.id);

        expect(commit).toHaveBeenNthCalledWith(1, types.EDIT_CANNED, {
          ...favorite,
          favorited_at: null,
        });
      });

      it('sends the unfavorite request', async () => {
        await setupFavorites().toggleFavorite(favorite.id);

        expect(CannedResponseFavoritesAPI.unfavorite).toHaveBeenCalledWith(2);
      });
    });

    describe('when the request fails', () => {
      beforeEach(() => {
        const error = Object.assign(new Error('Request failed'), {
          response: { data: { message: 'Limit reached' } },
        });
        CannedResponseFavoritesAPI.favorite.mockRejectedValue(error);
      });

      it('rejects with the server message', async () => {
        await expect(
          setupFavorites().toggleFavorite(shared.id)
        ).rejects.toThrow('Limit reached');
      });

      it('restores the star', async () => {
        await setupFavorites()
          .toggleFavorite(shared.id)
          .catch(() => {});

        expect(commit).toHaveBeenLastCalledWith(types.EDIT_CANNED, shared);
      });
    });
  });
});
