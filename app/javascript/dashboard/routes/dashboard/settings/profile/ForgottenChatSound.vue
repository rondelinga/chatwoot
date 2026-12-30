<script setup>
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useForgottenChatSound } from 'dashboard/composables/useForgottenChatSound';
import NotificationEventSound from './NotificationEventSound.vue';

const { t } = useI18n();
const { isEnabled, sound, setEnabled, setSound } = useForgottenChatSound();

const onEnabledChange = value => {
  setEnabled(value);
  useAlert(t('PROFILE_SETTINGS.FORM.API.UPDATE_SUCCESS'));
};

const onSoundChange = value => {
  setSound(value);
  useAlert(t('PROFILE_SETTINGS.FORM.API.UPDATE_SUCCESS'));
};
</script>

<template>
  <NotificationEventSound
    :label="t('FORGOTTEN_CHATS.SOUND')"
    :enabled="isEnabled"
    :sound="sound"
    @update:enabled="onEnabledChange"
    @update:sound="onSoundChange"
  />
</template>
