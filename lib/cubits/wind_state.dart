class WindState {
  const WindState({
    this.history = const [],
    this.result,
    this.error,
    this.busy = false,
  });
  final List<Map<String, dynamic>> history;
  final String? result, error;
  final bool busy;
}
