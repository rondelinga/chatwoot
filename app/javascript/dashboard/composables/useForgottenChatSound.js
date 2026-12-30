import { computed } from 'vue';
import { useUISettings } from 'dashboard/composables/useUISettings';

// Differs from the default sounds of new messages (pop) and new conversations (bell)
const DEFAULT_SOUND = 'chime';

export function useForgottenChatSound() {
  const { uiSettings, updateUISettings } = useUISettings();

  const isEnabled = computed(
    () => uiSettings.value.forgotten_chat_sound_enabled ?? true
  );
  const sound = computed(
    () => uiSettings.value.forgotten_chat_sound || DEFAULT_SOUND
  );

  const setEnabled = value =>
    updateUISettings({ forgotten_chat_sound_enabled: value });
  const setSound = value => updateUISettings({ forgotten_chat_sound: value });

  return { isEnabled, sound, setEnabled, setSound };
}
