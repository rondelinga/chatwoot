<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import {
  FORGOTTEN_LEVEL,
  useForgottenChatsStore,
} from 'dashboard/stores/forgottenChats';

const props = defineProps({
  conversationId: { type: Number, required: true },
  // Outlines the closest positioned parent
  showFrame: { type: Boolean, default: false },
});

defineOptions({ inheritAttrs: false });

const { t } = useI18n();
const forgottenChats = useForgottenChatsStore();

const level = computed(() => forgottenChats.getLevel(props.conversationId));
const isCritical = computed(() => level.value === FORGOTTEN_LEVEL.CRITICAL);

const color = computed(() =>
  isCritical.value
    ? forgottenChats.settings.critical_color
    : forgottenChats.settings.warning_color
);

const waitingTime = computed(() => {
  const waitingSeconds = forgottenChats.getWaitingSeconds(props.conversationId);
  const minutes = Math.floor(waitingSeconds / 60);
  const seconds = String(waitingSeconds % 60).padStart(2, '0');
  return `${minutes}:${seconds}`;
});

const reasonLabel = computed(() => {
  const { reason } = forgottenChats.chats[props.conversationId];
  return reason === 'customer_silent'
    ? t('FORGOTTEN_CHATS.REASON.CUSTOMER_SILENT')
    : t('FORGOTTEN_CHATS.REASON.AWAITING_REPLY');
});
</script>

<template>
  <template v-if="level">
    <!-- The colors are account settings, so they cannot be Tailwind classes -->
    <span
      v-if="showFrame"
      data-test-id="forgotten-chat-frame"
      class="absolute inset-0 pointer-events-none border-2 border-solid"
      :style="{ borderColor: color, backgroundColor: `${color}1A` }"
    />
    <span
      v-tooltip="reasonLabel"
      v-bind="$attrs"
      data-test-id="forgotten-chat-time"
      class="inline-flex items-center gap-1 px-1.5 rounded text-xs font-medium tabular-nums text-n-slate-12 w-fit shrink-0"
      :style="{ backgroundColor: `${color}40` }"
    >
      <Icon
        :icon="isCritical ? 'i-lucide-flame' : 'i-lucide-alarm-clock'"
        class="size-3"
        :style="{ color }"
      />
      {{ waitingTime }}
    </span>
  </template>
</template>
