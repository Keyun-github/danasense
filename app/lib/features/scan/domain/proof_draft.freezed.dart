// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'proof_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProofDraft {

/// A BCA transfer or a QRIS payment.
 DocumentKind get kind;/// An expense, or for BCA also a transfer between the user's own wallets.
 TransactionType get type;/// Without the [fee].
 int? get total;/// The recipient or the shop.
 String get party;/// `BCA ••••1234`: only to recognise where the money went, never sent.
 String? get account; DateTime get occurredAt; String? get walletId; String? get toWalletId; String? get categoryId;/// Rupiah paid on top of [total]; 0 for none.
 int get fee; String? get feeCategoryId; String get reference; String get note;/// What to tell the user when the proof does not say it succeeded.
 String? get statusWarning;/// The user knows that the money was sent all the same.
 bool get statusConfirmed; Set<ProofDoubt> get doubts; bool get possibleDuplicate;
/// Create a copy of ProofDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProofDraftCopyWith<ProofDraft> get copyWith => _$ProofDraftCopyWithImpl<ProofDraft>(this as ProofDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProofDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProofDraft&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.party, _this.party) || other.party == _this.party)&&(identical(other.account, _this.account) || other.account == _this.account)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.walletId, _this.walletId) || other.walletId == _this.walletId)&&(identical(other.toWalletId, _this.toWalletId) || other.toWalletId == _this.toWalletId)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.fee, _this.fee) || other.fee == _this.fee)&&(identical(other.feeCategoryId, _this.feeCategoryId) || other.feeCategoryId == _this.feeCategoryId)&&(identical(other.reference, _this.reference) || other.reference == _this.reference)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.statusWarning, _this.statusWarning) || other.statusWarning == _this.statusWarning)&&(identical(other.statusConfirmed, _this.statusConfirmed) || other.statusConfirmed == _this.statusConfirmed)&&const DeepCollectionEquality().equals(other.doubts, _this.doubts)&&(identical(other.possibleDuplicate, _this.possibleDuplicate) || other.possibleDuplicate == _this.possibleDuplicate));
}


@override
int get hashCode {
  final _this = this as ProofDraft;
  return Object.hash(runtimeType,_this.kind,_this.type,_this.total,_this.party,_this.account,_this.occurredAt,_this.walletId,_this.toWalletId,_this.categoryId,_this.fee,_this.feeCategoryId,_this.reference,_this.note,_this.statusWarning,_this.statusConfirmed,const DeepCollectionEquality().hash(_this.doubts),_this.possibleDuplicate);
}

@override
String toString() {
  final _this = this as ProofDraft;
  return 'ProofDraft(kind: ${_this.kind}, type: ${_this.type}, total: ${_this.total}, party: ${_this.party}, account: ${_this.account}, occurredAt: ${_this.occurredAt}, walletId: ${_this.walletId}, toWalletId: ${_this.toWalletId}, categoryId: ${_this.categoryId}, fee: ${_this.fee}, feeCategoryId: ${_this.feeCategoryId}, reference: ${_this.reference}, note: ${_this.note}, statusWarning: ${_this.statusWarning}, statusConfirmed: ${_this.statusConfirmed}, doubts: ${_this.doubts}, possibleDuplicate: ${_this.possibleDuplicate})';
}


}

/// @nodoc
abstract mixin class $ProofDraftCopyWith<$Res>  {
  factory $ProofDraftCopyWith(ProofDraft value, $Res Function(ProofDraft) _then) = _$ProofDraftCopyWithImpl;
@useResult
$Res call({
 DocumentKind kind, TransactionType type, int? total, String party, String? account, DateTime occurredAt, String? walletId, String? toWalletId, String? categoryId, int fee, String? feeCategoryId, String reference, String note, String? statusWarning, bool statusConfirmed, Set<ProofDoubt> doubts, bool possibleDuplicate
});




}
/// @nodoc
class _$ProofDraftCopyWithImpl<$Res>
    implements $ProofDraftCopyWith<$Res> {
  _$ProofDraftCopyWithImpl(this._self, this._then);

  final ProofDraft _self;
  final $Res Function(ProofDraft) _then;

/// Create a copy of ProofDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? type = null,Object? total = freezed,Object? party = null,Object? account = freezed,Object? occurredAt = null,Object? walletId = freezed,Object? toWalletId = freezed,Object? categoryId = freezed,Object? fee = null,Object? feeCategoryId = freezed,Object? reference = null,Object? note = null,Object? statusWarning = freezed,Object? statusConfirmed = null,Object? doubts = null,Object? possibleDuplicate = null,}) {
  return _then(ProofDraft(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DocumentKind,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,party: null == party ? _self.party : party // ignore: cast_nullable_to_non_nullable
as String,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as String?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,walletId: freezed == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String?,toWalletId: freezed == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,fee: null == fee ? _self.fee : fee // ignore: cast_nullable_to_non_nullable
as int,feeCategoryId: freezed == feeCategoryId ? _self.feeCategoryId : feeCategoryId // ignore: cast_nullable_to_non_nullable
as String?,reference: null == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,statusWarning: freezed == statusWarning ? _self.statusWarning : statusWarning // ignore: cast_nullable_to_non_nullable
as String?,statusConfirmed: null == statusConfirmed ? _self.statusConfirmed : statusConfirmed // ignore: cast_nullable_to_non_nullable
as bool,doubts: null == doubts ? _self.doubts : doubts // ignore: cast_nullable_to_non_nullable
as Set<ProofDoubt>,possibleDuplicate: null == possibleDuplicate ? _self.possibleDuplicate : possibleDuplicate // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ProofDraft].
extension ProofDraftPatterns on ProofDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProofDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProofDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProofDraft value)  $default,){
final _that = this;
switch (_that) {
case _ProofDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProofDraft value)?  $default,){
final _that = this;
switch (_that) {
case _ProofDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DocumentKind kind,  TransactionType type,  int? total,  String party,  String? account,  DateTime occurredAt,  String? walletId,  String? toWalletId,  String? categoryId,  int fee,  String? feeCategoryId,  String reference,  String note,  String? statusWarning,  bool statusConfirmed,  Set<ProofDoubt> doubts,  bool possibleDuplicate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProofDraft() when $default != null:
return $default(_that.kind,_that.type,_that.total,_that.party,_that.account,_that.occurredAt,_that.walletId,_that.toWalletId,_that.categoryId,_that.fee,_that.feeCategoryId,_that.reference,_that.note,_that.statusWarning,_that.statusConfirmed,_that.doubts,_that.possibleDuplicate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DocumentKind kind,  TransactionType type,  int? total,  String party,  String? account,  DateTime occurredAt,  String? walletId,  String? toWalletId,  String? categoryId,  int fee,  String? feeCategoryId,  String reference,  String note,  String? statusWarning,  bool statusConfirmed,  Set<ProofDoubt> doubts,  bool possibleDuplicate)  $default,) {final _that = this;
switch (_that) {
case _ProofDraft():
return $default(_that.kind,_that.type,_that.total,_that.party,_that.account,_that.occurredAt,_that.walletId,_that.toWalletId,_that.categoryId,_that.fee,_that.feeCategoryId,_that.reference,_that.note,_that.statusWarning,_that.statusConfirmed,_that.doubts,_that.possibleDuplicate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DocumentKind kind,  TransactionType type,  int? total,  String party,  String? account,  DateTime occurredAt,  String? walletId,  String? toWalletId,  String? categoryId,  int fee,  String? feeCategoryId,  String reference,  String note,  String? statusWarning,  bool statusConfirmed,  Set<ProofDoubt> doubts,  bool possibleDuplicate)?  $default,) {final _that = this;
switch (_that) {
case _ProofDraft() when $default != null:
return $default(_that.kind,_that.type,_that.total,_that.party,_that.account,_that.occurredAt,_that.walletId,_that.toWalletId,_that.categoryId,_that.fee,_that.feeCategoryId,_that.reference,_that.note,_that.statusWarning,_that.statusConfirmed,_that.doubts,_that.possibleDuplicate);case _:
  return null;

}
}

}

/// @nodoc


class _ProofDraft extends ProofDraft {
  const _ProofDraft({required this.kind, this.type = TransactionType.expense, this.total, this.party = '', this.account, required this.occurredAt, this.walletId, this.toWalletId, this.categoryId, this.fee = 0, this.feeCategoryId, this.reference = '', this.note = '', this.statusWarning, this.statusConfirmed = false,  Set<ProofDoubt> doubts = const {}, this.possibleDuplicate = false}): _doubts = doubts,super._();
  

/// A BCA transfer or a QRIS payment.
@override final  DocumentKind kind;
/// An expense, or for BCA also a transfer between the user's own wallets.
@override@JsonKey() final  TransactionType type;
/// Without the [fee].
@override final  int? total;
/// The recipient or the shop.
@override@JsonKey() final  String party;
/// `BCA ••••1234`: only to recognise where the money went, never sent.
@override final  String? account;
@override final  DateTime occurredAt;
@override final  String? walletId;
@override final  String? toWalletId;
@override final  String? categoryId;
/// Rupiah paid on top of [total]; 0 for none.
@override@JsonKey() final  int fee;
@override final  String? feeCategoryId;
@override@JsonKey() final  String reference;
@override@JsonKey() final  String note;
/// What to tell the user when the proof does not say it succeeded.
@override final  String? statusWarning;
/// The user knows that the money was sent all the same.
@override@JsonKey() final  bool statusConfirmed;
 final  Set<ProofDoubt> _doubts;
@override@JsonKey() Set<ProofDoubt> get doubts {
  if (_doubts is EqualUnmodifiableSetView) return _doubts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_doubts);
}

@override@JsonKey() final  bool possibleDuplicate;

/// Create a copy of ProofDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProofDraftCopyWith<_ProofDraft> get copyWith => __$ProofDraftCopyWithImpl<_ProofDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProofDraft&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.type, type) || other.type == type)&&(identical(other.total, total) || other.total == total)&&(identical(other.party, party) || other.party == party)&&(identical(other.account, account) || other.account == account)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.walletId, walletId) || other.walletId == walletId)&&(identical(other.toWalletId, toWalletId) || other.toWalletId == toWalletId)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.fee, fee) || other.fee == fee)&&(identical(other.feeCategoryId, feeCategoryId) || other.feeCategoryId == feeCategoryId)&&(identical(other.reference, reference) || other.reference == reference)&&(identical(other.note, note) || other.note == note)&&(identical(other.statusWarning, statusWarning) || other.statusWarning == statusWarning)&&(identical(other.statusConfirmed, statusConfirmed) || other.statusConfirmed == statusConfirmed)&&const DeepCollectionEquality().equals(other.doubts, _doubts)&&(identical(other.possibleDuplicate, possibleDuplicate) || other.possibleDuplicate == possibleDuplicate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,type,total,party,account,occurredAt,walletId,toWalletId,categoryId,fee,feeCategoryId,reference,note,statusWarning,statusConfirmed,const DeepCollectionEquality().hash(_doubts),possibleDuplicate);
}

@override
String toString() {
    return 'ProofDraft(kind: $kind, type: $type, total: $total, party: $party, account: $account, occurredAt: $occurredAt, walletId: $walletId, toWalletId: $toWalletId, categoryId: $categoryId, fee: $fee, feeCategoryId: $feeCategoryId, reference: $reference, note: $note, statusWarning: $statusWarning, statusConfirmed: $statusConfirmed, doubts: $doubts, possibleDuplicate: $possibleDuplicate)';
}


}

/// @nodoc
abstract mixin class _$ProofDraftCopyWith<$Res> implements $ProofDraftCopyWith<$Res> {
  factory _$ProofDraftCopyWith(_ProofDraft value, $Res Function(_ProofDraft) _then) = __$ProofDraftCopyWithImpl;
@override @useResult
$Res call({
 DocumentKind kind, TransactionType type, int? total, String party, String? account, DateTime occurredAt, String? walletId, String? toWalletId, String? categoryId, int fee, String? feeCategoryId, String reference, String note, String? statusWarning, bool statusConfirmed, Set<ProofDoubt> doubts, bool possibleDuplicate
});




}
/// @nodoc
class __$ProofDraftCopyWithImpl<$Res>
    implements _$ProofDraftCopyWith<$Res> {
  __$ProofDraftCopyWithImpl(this._self, this._then);

  final _ProofDraft _self;
  final $Res Function(_ProofDraft) _then;

/// Create a copy of ProofDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? type = null,Object? total = freezed,Object? party = null,Object? account = freezed,Object? occurredAt = null,Object? walletId = freezed,Object? toWalletId = freezed,Object? categoryId = freezed,Object? fee = null,Object? feeCategoryId = freezed,Object? reference = null,Object? note = null,Object? statusWarning = freezed,Object? statusConfirmed = null,Object? doubts = null,Object? possibleDuplicate = null,}) {
  return _then(_ProofDraft(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DocumentKind,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as TransactionType,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,party: null == party ? _self.party : party // ignore: cast_nullable_to_non_nullable
as String,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as String?,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,walletId: freezed == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String?,toWalletId: freezed == toWalletId ? _self.toWalletId : toWalletId // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,fee: null == fee ? _self.fee : fee // ignore: cast_nullable_to_non_nullable
as int,feeCategoryId: freezed == feeCategoryId ? _self.feeCategoryId : feeCategoryId // ignore: cast_nullable_to_non_nullable
as String?,reference: null == reference ? _self.reference : reference // ignore: cast_nullable_to_non_nullable
as String,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,statusWarning: freezed == statusWarning ? _self.statusWarning : statusWarning // ignore: cast_nullable_to_non_nullable
as String?,statusConfirmed: null == statusConfirmed ? _self.statusConfirmed : statusConfirmed // ignore: cast_nullable_to_non_nullable
as bool,doubts: null == doubts ? _self._doubts : doubts // ignore: cast_nullable_to_non_nullable
as Set<ProofDoubt>,possibleDuplicate: null == possibleDuplicate ? _self.possibleDuplicate : possibleDuplicate // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
