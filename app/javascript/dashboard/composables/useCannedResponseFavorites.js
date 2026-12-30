import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { throwErrorMessage } from 'dashboard/store/utils/api';
import types from 'dashboard/store/mutation-types';
import CannedResponseFavoritesAPI from 'dashboard/api/cannedResponseFavorites';

// Favorites lead in the order they were added, so a new one joins the end of the block.
// The other records keep their order.
export const liftFavorites = (records, favoritedAtById) => {
  const favoritedAt = record => favoritedAtById.get(record.id);
  const byFavoritedAt = (first, second) =>
    new Date(favoritedAt(first)) - new Date(favoritedAt(second));

  return [
    ...records.filter(record => favoritedAt(record)).sort(byFavoritedAt),
    ...records.filter(record => !favoritedAt(record)),
  ];
};

/**
 * The current agent's favorite canned responses. The list stays in the store: a toggle
 * edits the record there at once and puts it back if the request fails. The picker's own
 * records are matched to it by id, so they need no favorite field of their own.
 *
 * The limit counts favorites across all inboxes, while the picker lists one inbox, so the
 * count comes from the server. Stars wait while a toggle or the list is loading: two
 * toggles in flight can reach the server in reverse order, and a list answered before a
 * toggle would clear its new star.
 */
export function useCannedResponseFavorites() {
  const store = useStore();
  const { t } = useI18n();
  const cannedResponses = useMapGetter('getCannedResponses');
  const uiFlags = useMapGetter('getUIFlags');

  const favoritesCount = ref(null);
  const isToggling = ref(false);

  const favoritedAtById = computed(
    () =>
      new Map(
        cannedResponses.value
          .filter(response => response.favorited_at)
          .map(response => [response.id, response.favorited_at])
      )
  );
  const hasFavorites = computed(() => favoritedAtById.value.size > 0);

  const limit = computed(() => favoritesCount.value?.limit ?? 0);
  const isLimitReached = computed(
    () =>
      Boolean(favoritesCount.value) &&
      favoritesCount.value.count >= favoritesCount.value.limit
  );
  const isBusy = computed(
    () =>
      isToggling.value || uiFlags.value.fetchingList || !favoritesCount.value
  );

  const orderFavoritesFirst = records =>
    liftFavorites(records, favoritedAtById.value);

  // Spread into a picker item after its group, so a favorite moves under its own heading
  const favoriteFieldsFor = record =>
    favoritedAtById.value.has(record.id)
      ? { isFavorite: true, group: t('CANNED_MGMT.PICKER.FAVORITES') }
      : { isFavorite: false };

  const findRecord = id =>
    cannedResponses.value.find(response => response.id === id);

  const setFavoritedAt = (record, favoritedAt) => {
    store.commit(types.EDIT_CANNED, { ...record, favorited_at: favoritedAt });
  };

  // Without the count the stars stay inactive; the picker itself keeps working
  const fetchFavoritesCount = async () => {
    try {
      const { data } = await CannedResponseFavoritesAPI.getCount();
      favoritesCount.value = data;
    } catch (error) {
      // Ignore error
    }
  };

  const toggleFavorite = async id => {
    const record = findRecord(id);
    const previousFavoritedAt = record.favorited_at;
    isToggling.value = true;
    setFavoritedAt(
      record,
      previousFavoritedAt ? null : new Date().toISOString()
    );

    try {
      const { data } = previousFavoritedAt
        ? await CannedResponseFavoritesAPI.unfavorite(id)
        : await CannedResponseFavoritesAPI.favorite(id);
      favoritesCount.value = data;
    } catch (error) {
      const current = findRecord(id);
      if (current) setFavoritedAt(current, previousFavoritedAt);
      throwErrorMessage(error);
    } finally {
      isToggling.value = false;
    }
  };

  fetchFavoritesCount();

  return {
    orderFavoritesFirst,
    favoriteFieldsFor,
    hasFavorites,
    limit,
    isLimitReached,
    isBusy,
    toggleFavorite,
  };
}
