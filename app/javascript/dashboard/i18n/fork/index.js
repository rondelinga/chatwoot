// Fork translations live apart from the upstream locale files, so a rebase on upstream does not
// conflict on them. Each file holds only the keys the fork adds or changes, named after the
// upstream file it extends, and is merged over the upstream translations key by key.
const forkFiles = import.meta.glob('./*/*.json', {
  eager: true,
  import: 'default',
});

const isObject = value =>
  value !== null && typeof value === 'object' && !Array.isArray(value);

export const deepMerge = (target, source) => {
  const merged = { ...target };
  Object.entries(source).forEach(([key, value]) => {
    merged[key] =
      isObject(value) && isObject(merged[key])
        ? deepMerge(merged[key], value)
        : value;
  });
  return merged;
};

export const withForkTranslations = messages => {
  const merged = { ...messages };
  Object.entries(forkFiles).forEach(([path, translations]) => {
    const locale = path.split('/')[1];
    merged[locale] = deepMerge(merged[locale] || {}, translations);
  });
  return merged;
};
