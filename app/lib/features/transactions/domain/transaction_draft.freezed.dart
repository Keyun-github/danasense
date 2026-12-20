// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LineDraft {

 String? get categoryId; int? get amount; String get description;
/// Create a copy of LineDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LineDraftCopyWith<LineDraft> get copyWith => _$LineDraftCopyWithImpl<LineDraft>(this as LineDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LineDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LineDraft&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.description, _this.description) || other.description == _this.description));
}


@override
int get hashCode {
  final _this = this as LineDraft;
  return Object.hash(runtimeType,_this.categoryId,_this.amount,_this.description);
}

@override
String toString() {
  final _this = this as LineDraft;
  return 'LineDraft(categoryId: ${_this.categoryId}, amount: ${_this.amount}, description: ${_this.description})';
}


}

/// @nodoc
abstract mixin class $LineDraftCopyWith<$Res>  {
  factory $LineDraftCopyWith(LineDraft value, $Res Function(LineDraft) _then) = _$LineDraftCopyWithImpl;
@useResult
$Res call({
 String? categoryId, int? amount, String description
});




}
/// @nodoc
class _$LineDraftCopyWithImpl<$Res>
    implements $LineDraftCopyWith<$Res> {
  _$LineDraftCopyWithImpl(this._self, this._then);

  final LineDraft _self;
  final $Res Function(LineDraft) _then;

/// Create a copy of LineDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? categoryId = freezed,Object? amount = freezed,Object? description = null,}) {
  return _then(LineDraft(
categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [LineDraft].
extension LineDraftPatterns on LineDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LineDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LineDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LineDraft value)  $default,){
final _that = this;
switch (_that) {
case _LineDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LineDraft value)?  $default,){
final _that = this;
switch (_that) {
case _LineDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? categoryId,  int? amount,  String description)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LineDraft() when $default != null:
return $default(_that.categoryId,_that.amount,_that.description);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? categoryId,  int? amount,  String description)  $default,) {final _that = this;
switch (_that) {
case _LineDraft():
return $default(_that.categoryId,_that.amount,_that.description);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? categoryId,  int? amount,  String description)?  $default,) {final _that = this;
switch (_that) {
case _LineDraft() when $default != null:
return $default(_that.categoryId,_that.amount,_that.description);case _:
  return null;

}
}

}

/// @nodoc


class _LineDraft implements LineDraft {
  const _LineDraft({this.categoryId, this.amount, this.description = ''});
  

@override final  String? categoryId;
@override final  int? amount;
@override@JsonKey() final  String description;

/// Create a copy of LineDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LineDraftCopyWith<_LineDraft> get copyWith => __$LineDraftCopyWithImpl<_LineDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LineDraft&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.description, description) || other.description == description));
}


@override
int get hashCode {
    return Object.hash(runtimeType,categoryId,amount,description);
}

@override
String toString() {
    return 'LineDraft(categoryId: $categoryId, amount: $amount, description: $description)';
}


}

/// @nodoc
abstract mixin class _$LineDraftCopyWith<$Res> implements $LineDraftCopyWith<$Res> {
  factory _$LineDraftCopyWith(_LineDraft value, $Res Function(_LineDraft) _then) = __$LineDraftCopyWithImpl;
@override @useResult
$Res call({
 String? categoryId, int? amount, String description
});




}
/// @nodoc
class __$LineDraftCopyWithImpl<$Res>
    implements _$LineDraftCopyWith<$Res> {
  __$LineDraftCopyWithImpl(this._self, this._then);

  final _LineDraft _self;
  final $Res Function(_LineDraft) _then;

/// Create a copy of LineDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? categoryId = freezed,Object? amount = freezed,Object? description = null,}) {
  return _then(_LineDraft(
categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$TransactionDraft {

 TransactionType get type; String? get walletId; String? get toWalletId; DateTime get occurredAt; int? get transferAmount; List<LineDraft> get lines; String get merchant; String get note;
/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionDraftCopyWith<TransactionDraft> get copyWith => _$TransactionDraftCopyWithImpl<TransactionDraft>(this as TransactionDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionDraft&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.walletId, _this.walletId) || other.walletId == _this.walletId)&&(identical(other.toWalletId, _this.toWalletId) || other.toWalletId == _this.toWalletId)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.transferAmount, _this.transferAmount) || other.transferAmount == _this.transferAmount)&&const DeepCollectionEquality().equals(other.lines, _this.lines)&&(identical(other.merchant, _this.merchant) || other.merchant == _this.merchant)&&(identical(other.note, _this.note) || other.note == _this.note));
}


@override
int get hashCode {
  final _this = this as TransactionDraft;
  return Object.hash(runtimeType,_this.type,_this.walletId,_this.toWalletId,_this.occurredAt,_this.transferAmount,const DeepCollectionEquality().hash(_this.lines),_this.merchant,_this.note);
}

@override
String toString() {
  final _this = this as TransactionDraft;
  return 'TransactionDraft(type: ${_this.type}, walletId: ${_this.walletId}, toWalletId: ${_this.toWalletId}, occurredAt: ${_this.occurredAt}, transferAmount: ${_this.transferAmount}, lines: ${_this.lines}, merchant: ${_this.merchant}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $TransactionDraftCopyWith<$Res>  {
  factory $TransactionDraftCopyWith(TransactionDraft value, $Res Function(TransactionDraft) _then) = _$TransactionDraftCopyWithImpl;
@useResult
$Res call({
 TransactionType type, String? walletId, String? toWalletId, DateTime occurredAt, int? transferAmount, List<LineDraft> lines, String merchant, String note
});




}
/// @nodoc
class _$TransactionDraftCopyWithImpl<$Res>
    implements $TransactionDraftCopyWith<$Res> {
  _$TransactionDraftCopyWithImpl(this._self, this._then);

  final TransactionDraft _self;
  final $Res Function(TransactionDraft) _then;

/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? walletId = freezed,Object? toWalletId = freezed,Object? occurredAt = null,Object? transferAmount = freezed,Object? lines = null,Object? merchant = null,Object? note = null,}) {
  return _then(TransactionDraft(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,walletId: freezed == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String?,toWalletId: freezed == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,transferAmount: freezed == transferAmount ? _self.transferAmount : transferAmount // ignore: cast_nullable_to_non_nullable
as int?,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<LineDraft>,merchant: null == merchant ? _self.merchant : merchant // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionDraft].
extension TransactionDraftPatterns on TransactionDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionDraft value)  $default,){
final _that = this;
switch (_that) {
case _TransactionDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionDraft value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TransactionType type,  String? walletId,  String? toWalletId,  DateTime occurredAt,  int? transferAmount,  List<LineDraft> lines,  String merchant,  String note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
return $default(_that.type,_that.walletId,_that.toWalletId,_that.occurredAt,_that.transferAmount,_that.lines,_that.merchant,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TransactionType type,  String? walletId,  String? toWalletId,  DateTime occurredAt,  int? transferAmount,  List<LineDraft> lines,  String merchant,  String note)  $default,) {final _that = this;
switch (_that) {
case _TransactionDraft():
return $default(_that.type,_that.walletId,_that.toWalletId,_that.occurredAt,_that.transferAmount,_that.lines,_that.merchant,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TransactionType type,  String? walletId,  String? toWalletId,  DateTime occurredAt,  int? transferAmount,  List<LineDraft> lines,  String merchant,  String note)?  $default,) {final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
return $default(_that.type,_that.walletId,_that.toWalletId,_that.occurredAt,_that.transferAmount,_that.lines,_that.merchant,_that.note);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionDraft extends TransactionDraft {
  const _TransactionDraft({required this.type, this.walletId, this.toWalletId, required this.occurredAt, this.transferAmount,  List<LineDraft> lines = const [], this.merchant = '', this.note = ''}): _lines = lines,super._();
  

@override final  TransactionType type;
@override final  String? walletId;
@override final  String? toWalletId;
@override final  DateTime occurredAt;
@override final  int? transferAmount;
 final  List<LineDraft> _lines;
@override@JsonKey() List<LineDraft> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

@override@JsonKey() final  String merchant;
@override@JsonKey() final  String note;

/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionDraftCopyWith<_TransactionDraft> get copyWith => __$TransactionDraftCopyWithImpl<_TransactionDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionDraft&&(identical(other.type, type) || other.type == type)&&(identical(other.walletId, walletId) || other.walletId == walletId)&&(identical(other.toWalletId, toWalletId) || other.toWalletId == toWalletId)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.transferAmount, transferAmount) || other.transferAmount == transferAmount)&&const DeepCollectionEquality().equals(other.lines, _lines)&&(identical(other.merchant, merchant) || other.merchant == merchant)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode {
    return Object.hash(runtimeType,type,walletId,toWalletId,occurredAt,transferAmount,const DeepCollectionEquality().hash(_lines),merchant,note);
}

@override
String toString() {
    return 'TransactionDraft(type: $type, walletId: $walletId, toWalletId: $toWalletId, occurredAt: $occurredAt, transferAmount: $transferAmount, lines: $lines, merchant: $merchant, note: $note)';
}


}

/// @nodoc
abstract mixin class _$TransactionDraftCopyWith<$Res> implements $TransactionDraftCopyWith<$Res> {
  factory _$TransactionDraftCopyWith(_TransactionDraft value, $Res Function(_TransactionDraft) _then) = __$TransactionDraftCopyWithImpl;
@override @useResult
$Res call({
 TransactionType type, String? walletId, String? toWalletId, DateTime occurredAt, int? transferAmount, List<LineDraft> lines, String merchant, String note
});




}
/// @nodoc
class __$TransactionDraftCopyWithImpl<$Res>
    implements _$TransactionDraftCopyWith<$Res> {
  __$TransactionDraftCopyWithImpl(this._self, this._then);

  final _TransactionDraft _self;
  final $Res Function(_TransactionDraft) _then;

/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? walletId = freezed,Object? toWalletId = freezed,Object? occurredAt = null,Object? transferAmount = freezed,Object? lines = null,Object? merchant = null,Object? note = null,}) {
  return _then(_TransactionDraft(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,walletId: freezed == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String?,toWalletId: freezed == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,transferAmount: freezed == transferAmount ? _self.transferAmount : transferAmount // ignore: cast_nullable_to_non_nullable
as int?,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<LineDraft>,merchant: null == merchant ? _self.merchant : merchant // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
