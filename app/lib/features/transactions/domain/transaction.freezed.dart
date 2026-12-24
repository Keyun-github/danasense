// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TransactionLine {

 String get id; String get categoryId; String? get description; int get amount; int get sortOrder;
/// Create a copy of TransactionLine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionLineCopyWith<TransactionLine> get copyWith => _$TransactionLineCopyWithImpl<TransactionLine>(this as TransactionLine, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionLine;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionLine&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TransactionLine;
  return Object.hash(runtimeType,_this.id,_this.categoryId,_this.description,_this.amount,_this.sortOrder);
}

@override
String toString() {
  final _this = this as TransactionLine;
  return 'TransactionLine(id: ${_this.id}, categoryId: ${_this.categoryId}, description: ${_this.description}, amount: ${_this.amount}, sortOrder: ${_this.sortOrder})';
}


}

/// @nodoc
abstract mixin class $TransactionLineCopyWith<$Res>  {
  factory $TransactionLineCopyWith(TransactionLine value, $Res Function(TransactionLine) _then) = _$TransactionLineCopyWithImpl;
@useResult
$Res call({
 String id, String categoryId, String? description, int amount, int sortOrder
});




}
/// @nodoc
class _$TransactionLineCopyWithImpl<$Res>
    implements $TransactionLineCopyWith<$Res> {
  _$TransactionLineCopyWithImpl(this._self, this._then);

  final TransactionLine _self;
  final $Res Function(TransactionLine) _then;

/// Create a copy of TransactionLine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? categoryId = null,Object? description = freezed,Object? amount = null,Object? sortOrder = null,}) {
  return _then(TransactionLine(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionLine].
extension TransactionLinePatterns on TransactionLine {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionLine value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionLine() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionLine value)  $default,){
final _that = this;
switch (_that) {
case _TransactionLine():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionLine value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionLine() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String categoryId,  String? description,  int amount,  int sortOrder)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionLine() when $default != null:
return $default(_that.id,_that.categoryId,_that.description,_that.amount,_that.sortOrder);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String categoryId,  String? description,  int amount,  int sortOrder)  $default,) {final _that = this;
switch (_that) {
case _TransactionLine():
return $default(_that.id,_that.categoryId,_that.description,_that.amount,_that.sortOrder);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String categoryId,  String? description,  int amount,  int sortOrder)?  $default,) {final _that = this;
switch (_that) {
case _TransactionLine() when $default != null:
return $default(_that.id,_that.categoryId,_that.description,_that.amount,_that.sortOrder);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _TransactionLine implements TransactionLine {
  const _TransactionLine({required this.id, required this.categoryId, required this.description, required this.amount, required this.sortOrder});
  factory _TransactionLine.fromJson(Map<String, dynamic> json) => _$TransactionLineFromJson(json);

@override final  String id;
@override final  String categoryId;
@override final  String? description;
@override final  int amount;
@override final  int sortOrder;

/// Create a copy of TransactionLine
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionLineCopyWith<_TransactionLine> get copyWith => __$TransactionLineCopyWithImpl<_TransactionLine>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionLine&&(identical(other.id, id) || other.id == id)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.description, description) || other.description == description)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,categoryId,description,amount,sortOrder);
}

@override
String toString() {
    return 'TransactionLine(id: $id, categoryId: $categoryId, description: $description, amount: $amount, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class _$TransactionLineCopyWith<$Res> implements $TransactionLineCopyWith<$Res> {
  factory _$TransactionLineCopyWith(_TransactionLine value, $Res Function(_TransactionLine) _then) = __$TransactionLineCopyWithImpl;
@override @useResult
$Res call({
 String id, String categoryId, String? description, int amount, int sortOrder
});




}
/// @nodoc
class __$TransactionLineCopyWithImpl<$Res>
    implements _$TransactionLineCopyWith<$Res> {
  __$TransactionLineCopyWithImpl(this._self, this._then);

  final _TransactionLine _self;
  final $Res Function(_TransactionLine) _then;

/// Create a copy of TransactionLine
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? categoryId = null,Object? description = freezed,Object? amount = null,Object? sortOrder = null,}) {
  return _then(_TransactionLine(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$Transaction {

 String get id; TransactionType get type; String get walletId; String? get toWalletId; DateTime get occurredAt; int get totalAmount; String? get merchantOrParty; String? get note;@JsonKey(name: 'transaction_lines') List<TransactionLine> get lines;/// The database's `transaction_source`.
 String get source;/// For an admin fee: the transfer it belongs to, which takes it along when
/// it is deleted.
 String? get relatedTransactionId;/// Printed on a proof. Only read by `listAll`.
 String? get referenceNo;
/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionCopyWith<Transaction> get copyWith => _$TransactionCopyWithImpl<Transaction>(this as Transaction, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Transaction;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Transaction&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.walletId, _this.walletId) || other.walletId == _this.walletId)&&(identical(other.toWalletId, _this.toWalletId) || other.toWalletId == _this.toWalletId)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.totalAmount, _this.totalAmount) || other.totalAmount == _this.totalAmount)&&(identical(other.merchantOrParty, _this.merchantOrParty) || other.merchantOrParty == _this.merchantOrParty)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.lines, _this.lines)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.relatedTransactionId, _this.relatedTransactionId) || other.relatedTransactionId == _this.relatedTransactionId)&&(identical(other.referenceNo, _this.referenceNo) || other.referenceNo == _this.referenceNo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Transaction;
  return Object.hash(runtimeType,_this.id,_this.type,_this.walletId,_this.toWalletId,_this.occurredAt,_this.totalAmount,_this.merchantOrParty,_this.note,const DeepCollectionEquality().hash(_this.lines),_this.source,_this.relatedTransactionId,_this.referenceNo);
}

@override
String toString() {
  final _this = this as Transaction;
  return 'Transaction(id: ${_this.id}, type: ${_this.type}, walletId: ${_this.walletId}, toWalletId: ${_this.toWalletId}, occurredAt: ${_this.occurredAt}, totalAmount: ${_this.totalAmount}, merchantOrParty: ${_this.merchantOrParty}, note: ${_this.note}, lines: ${_this.lines}, source: ${_this.source}, relatedTransactionId: ${_this.relatedTransactionId}, referenceNo: ${_this.referenceNo})';
}


}

/// @nodoc
abstract mixin class $TransactionCopyWith<$Res>  {
  factory $TransactionCopyWith(Transaction value, $Res Function(Transaction) _then) = _$TransactionCopyWithImpl;
@useResult
$Res call({
 String id, TransactionType type, String walletId, String? toWalletId, DateTime occurredAt, int totalAmount, String? merchantOrParty, String? note,@JsonKey(name: 'transaction_lines') List<TransactionLine> lines, String source, String? relatedTransactionId, String? referenceNo
});




}
/// @nodoc
class _$TransactionCopyWithImpl<$Res>
    implements $TransactionCopyWith<$Res> {
  _$TransactionCopyWithImpl(this._self, this._then);

  final Transaction _self;
  final $Res Function(Transaction) _then;

/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? walletId = null,Object? toWalletId = freezed,Object? occurredAt = null,Object? totalAmount = null,Object? merchantOrParty = freezed,Object? note = freezed,Object? lines = null,Object? source = null,Object? relatedTransactionId = freezed,Object? referenceNo = freezed,}) {
  return _then(Transaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,walletId: null == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String,toWalletId: freezed == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,totalAmount: null == totalAmount ? _self.totalAmount : totalAmount // ignore: cast_nullable_to_non_nullable
as int,merchantOrParty: freezed == merchantOrParty ? _self.merchantOrParty : merchantOrParty // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<TransactionLine>,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,relatedTransactionId: freezed == relatedTransactionId ? _self.relatedTransactionId : relatedTransactionId // ignore: cast_nullable_to_non_nullable
as String?,referenceNo: freezed == referenceNo ? _self.referenceNo : referenceNo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Transaction].
extension TransactionPatterns on Transaction {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Transaction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Transaction() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Transaction value)  $default,){
final _that = this;
switch (_that) {
case _Transaction():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Transaction value)?  $default,){
final _that = this;
switch (_that) {
case _Transaction() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TransactionType type,  String walletId,  String? toWalletId,  DateTime occurredAt,  int totalAmount,  String? merchantOrParty,  String? note, @JsonKey(name: 'transaction_lines')  List<TransactionLine> lines,  String source,  String? relatedTransactionId,  String? referenceNo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Transaction() when $default != null:
return $default(_that.id,_that.type,_that.walletId,_that.toWalletId,_that.occurredAt,_that.totalAmount,_that.merchantOrParty,_that.note,_that.lines,_that.source,_that.relatedTransactionId,_that.referenceNo);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TransactionType type,  String walletId,  String? toWalletId,  DateTime occurredAt,  int totalAmount,  String? merchantOrParty,  String? note, @JsonKey(name: 'transaction_lines')  List<TransactionLine> lines,  String source,  String? relatedTransactionId,  String? referenceNo)  $default,) {final _that = this;
switch (_that) {
case _Transaction():
return $default(_that.id,_that.type,_that.walletId,_that.toWalletId,_that.occurredAt,_that.totalAmount,_that.merchantOrParty,_that.note,_that.lines,_that.source,_that.relatedTransactionId,_that.referenceNo);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TransactionType type,  String walletId,  String? toWalletId,  DateTime occurredAt,  int totalAmount,  String? merchantOrParty,  String? note, @JsonKey(name: 'transaction_lines')  List<TransactionLine> lines,  String source,  String? relatedTransactionId,  String? referenceNo)?  $default,) {final _that = this;
switch (_that) {
case _Transaction() when $default != null:
return $default(_that.id,_that.type,_that.walletId,_that.toWalletId,_that.occurredAt,_that.totalAmount,_that.merchantOrParty,_that.note,_that.lines,_that.source,_that.relatedTransactionId,_that.referenceNo);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _Transaction extends Transaction {
  const _Transaction({required this.id, required this.type, required this.walletId, required this.toWalletId, required this.occurredAt, required this.totalAmount, required this.merchantOrParty, required this.note, @JsonKey(name: 'transaction_lines') required  List<TransactionLine> lines, this.source = 'manual', this.relatedTransactionId, this.referenceNo}): _lines = lines,super._();
  factory _Transaction.fromJson(Map<String, dynamic> json) => _$TransactionFromJson(json);

@override final  String id;
@override final  TransactionType type;
@override final  String walletId;
@override final  String? toWalletId;
@override final  DateTime occurredAt;
@override final  int totalAmount;
@override final  String? merchantOrParty;
@override final  String? note;
 final  List<TransactionLine> _lines;
@override@JsonKey(name: 'transaction_lines') List<TransactionLine> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

/// The database's `transaction_source`.
@override@JsonKey() final  String source;
/// For an admin fee: the transfer it belongs to, which takes it along when
/// it is deleted.
@override final  String? relatedTransactionId;
/// Printed on a proof. Only read by `listAll`.
@override final  String? referenceNo;

/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionCopyWith<_Transaction> get copyWith => __$TransactionCopyWithImpl<_Transaction>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Transaction&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.walletId, walletId) || other.walletId == walletId)&&(identical(other.toWalletId, toWalletId) || other.toWalletId == toWalletId)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.totalAmount, totalAmount) || other.totalAmount == totalAmount)&&(identical(other.merchantOrParty, merchantOrParty) || other.merchantOrParty == merchantOrParty)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.lines, _lines)&&(identical(other.source, source) || other.source == source)&&(identical(other.relatedTransactionId, relatedTransactionId) || other.relatedTransactionId == relatedTransactionId)&&(identical(other.referenceNo, referenceNo) || other.referenceNo == referenceNo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,type,walletId,toWalletId,occurredAt,totalAmount,merchantOrParty,note,const DeepCollectionEquality().hash(_lines),source,relatedTransactionId,referenceNo);
}

@override
String toString() {
    return 'Transaction(id: $id, type: $type, walletId: $walletId, toWalletId: $toWalletId, occurredAt: $occurredAt, totalAmount: $totalAmount, merchantOrParty: $merchantOrParty, note: $note, lines: $lines, source: $source, relatedTransactionId: $relatedTransactionId, referenceNo: $referenceNo)';
}


}

/// @nodoc
abstract mixin class _$TransactionCopyWith<$Res> implements $TransactionCopyWith<$Res> {
  factory _$TransactionCopyWith(_Transaction value, $Res Function(_Transaction) _then) = __$TransactionCopyWithImpl;
@override @useResult
$Res call({
 String id, TransactionType type, String walletId, String? toWalletId, DateTime occurredAt, int totalAmount, String? merchantOrParty, String? note,@JsonKey(name: 'transaction_lines') List<TransactionLine> lines, String source, String? relatedTransactionId, String? referenceNo
});




}
/// @nodoc
class __$TransactionCopyWithImpl<$Res>
    implements _$TransactionCopyWith<$Res> {
  __$TransactionCopyWithImpl(this._self, this._then);

  final _Transaction _self;
  final $Res Function(_Transaction) _then;

/// Create a copy of Transaction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? walletId = null,Object? toWalletId = freezed,Object? occurredAt = null,Object? totalAmount = null,Object? merchantOrParty = freezed,Object? note = freezed,Object? lines = null,Object? source = null,Object? relatedTransactionId = freezed,Object? referenceNo = freezed,}) {
  return _then(_Transaction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,walletId: null == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String,toWalletId: freezed == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,totalAmount: null == totalAmount ? _self.totalAmount : totalAmount // ignore: cast_nullable_to_non_nullable
as int,merchantOrParty: freezed == merchantOrParty ? _self.merchantOrParty : merchantOrParty // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<TransactionLine>,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,relatedTransactionId: freezed == relatedTransactionId ? _self.relatedTransactionId : relatedTransactionId // ignore: cast_nullable_to_non_nullable
as String?,referenceNo: freezed == referenceNo ? _self.referenceNo : referenceNo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
