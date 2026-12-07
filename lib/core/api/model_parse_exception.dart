import 'package:meal_planner/core/api/api_exception.dart';

/// Describes a model that could not be parsed: which [resource] ("meal"),
/// which [field] (or place in the payload) and the original [cause].
///
/// Design choice: a small value class with one static helper, not a bare
/// function. The data (resource, field, cause) stays inspectable in tests, and
/// the message format "resource.field: cause" is written in exactly one place.
/// Despite the name it is never thrown: the only public failure type is the
/// sealed ApiException, so screens switch on one hierarchy (R6) and
/// [toBadResponse] converts this value into a BadResponseException (R15).
class ModelParseException {
  const ModelParseException({
    required this.resource,
    required this.field,
    this.cause,
  });

  final String resource;
  final String field;
  final Object? cause;

  String get message => '$resource.$field: ${cause ?? 'invalid value'}';

  BadResponseException toBadResponse() => BadResponseException(message);

  /// Runs [parse] (normally a `Model.fromJson(...)`). A failing cast
  /// (TypeError) or date (FormatException) becomes a BadResponseException
  /// naming [resource] and [field]. Any other error is a bug and passes
  /// through untouched.
  ///
  /// A TypeError does not carry the JSON key that failed, so [field] is where
  /// the repository was in the payload (for example `meals[2]`).
  static T guard<T>({
    required String resource,
    required String field,
    required T Function() parse,
  }) {
    try {
      return parse();
    } on TypeError catch (e) {
      throw ModelParseException(
        resource: resource,
        field: field,
        cause: e,
      ).toBadResponse();
    } on FormatException catch (e) {
      throw ModelParseException(
        resource: resource,
        field: field,
        cause: e,
      ).toBadResponse();
    }
  }
}
