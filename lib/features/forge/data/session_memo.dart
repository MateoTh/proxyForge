/// Mémo de session : une réponse est gardée, un échec ne l'est pas.
Future<T> sessionMemo<K, T>(
  Map<K, Future<T>> memo,
  K key,
  Future<T> Function() request,
) {
  final known = memo[key];
  if (known != null) return known;
  final future = request();
  memo[key] = future;
  future.then<void>(
    (_) {},
    onError: (Object _) {
      if (identical(memo[key], future)) memo.remove(key);
    },
  );
  return future;
}
