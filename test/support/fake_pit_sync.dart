abstract interface class FakePitSync<T> {
  List<T> get upserts;
  List<String> get deletes;
  void emit(List<T> items);
  void emitError(Object error);
}
