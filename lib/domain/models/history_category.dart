/// The habits the History screen can show. The screen opens on [meditation].
enum HistoryCategory {
  meditation(id: 0, label: 'Meditation'),
  hydration(id: 1, label: 'Hydration');

  final int id;

  /// The name in the dropdown, and the start of the screen title
  /// ("Meditation history").
  final String label;

  const HistoryCategory({required this.id, required this.label});
}
