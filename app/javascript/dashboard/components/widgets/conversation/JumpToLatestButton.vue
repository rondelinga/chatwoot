<script setup>
import { computed } from 'vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';

const props = defineProps({
  count: {
    type: Number,
    default: 0,
  },
  isReplyFolded: {
    type: Boolean,
    default: false,
  },
});

const MAX_COUNT = 9;

const countLabel = computed(() =>
  props.count > MAX_COUNT ? `${MAX_COUNT}+` : props.count
);
</script>

<template>
  <button
    type="button"
    class="absolute z-20 bottom-full end-4 flex size-11 items-center justify-center rounded-full border border-n-strong bg-n-solid-2 text-n-slate-12 shadow-md hover:bg-n-solid-3"
    :class="isReplyFolded ? 'mb-[4.5rem]' : 'mb-3'"
    :aria-label="$t('CONVERSATION.JUMP_TO_NEW_MESSAGES')"
  >
    <Icon icon="i-lucide-arrow-down" class="size-5" />
    <span
      v-if="count"
      class="absolute -top-1.5 -end-1.5 flex h-5 min-w-5 items-center justify-center rounded-full bg-n-brand px-1 text-label-small font-semibold leading-none text-white ring-2 ring-n-surface-1"
    >
      {{ countLabel }}
    </span>
  </button>
</template>
