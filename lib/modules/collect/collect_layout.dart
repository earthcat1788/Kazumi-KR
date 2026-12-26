enum CollectLayout {
  list('목록'),
  cards('카드');

  const CollectLayout(this.label);

  final String label;

  static CollectLayout fromValue(String value) =>
      value == cards.name ? cards : list;
}
