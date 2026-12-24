import { computed } from 'vue';
import { usePolicy } from 'dashboard/composables/usePolicy';

// Unlike useAdmin, does not count administrators who were given a custom role
export function useFullAdmin() {
  const { checkPermissions } = usePolicy();
  const isAdmin = computed(() => checkPermissions(['administrator']));

  return { isAdmin };
}
