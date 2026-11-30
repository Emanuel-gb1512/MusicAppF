/// Claves únicas para los elementos de la cola, aunque la misma canción aparezca varias
/// veces: "id#1", "id#2"... Sirven para que la lista reordenable distinga cada fila.
List<String> queueItemKeys(List<String> ids) {
  final seen = <String, int>{};

  return ids.map((id) {
    final count = (seen[id] ?? 0) + 1;
    seen[id] = count;

    return '$id#$count';
  }).toList();
}