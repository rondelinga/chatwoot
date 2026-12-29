<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  isFavorite: {
    type: Boolean,
    default: false,
  },
  isLimitReached: {
    type: Boolean,
    default: false,
  },
  isBusy: {
    type: Boolean,
    default: false,
  },
  limit: {
    type: Number,
    default: 0,
  },
});

const emit = defineEmits(['toggle']);

const { t } = useI18n();

// At the limit only a favorite's star still works, to remove it
const isHeldByLimit = computed(() => !props.isFavorite && props.isLimitReached);
const isInactive = computed(() => props.isBusy || isHeldByLimit.value);

const label = computed(() => {
  if (props.isFavorite) return t('CANNED_MGMT.PICKER.REMOVE_FAVORITE');
  if (isHeldByLimit.value) {
    return t('CANNED_MGMT.PICKER.FAVORITE_LIMIT', { limit: props.limit });
  }
  return t('CANNED_MGMT.PICKER.ADD_FAVORITE');
});

const onClick = () => {
  if (!isInactive.value) emit('toggle');
};
</script>

<template>
  <button
    type="button"
    :title="label"
    :aria-label="label"
    :aria-pressed="isFavorite"
    :aria-disabled="isInactive"
    class="grid flex-shrink-0 rounded-md size-6 place-items-center hover:bg-n-alpha-2"
    :class="{ 'opacity-50 cursor-not-allowed': isHeldByLimit }"
    @mousedown.prevent
    @click.stop="onClick"
  >
    <Icon
      :icon="isFavorite ? 'i-ph-star-fill' : 'i-ph-star'"
      class="size-3.5"
      :class="isFavorite ? 'text-n-amber-9' : 'text-n-slate-10'"
    />
  </button>
</template>
