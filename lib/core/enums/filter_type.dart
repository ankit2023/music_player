enum SongFilterType {
  all(label: 'All Songs'),
  recentlyAdded(label: 'Recently Added'),
  artist(label: 'Artists'),
  album(label: 'Albums'),
  duration(label: 'Longest');

  const SongFilterType({required this.label});
  final String label;
}
