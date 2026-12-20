// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wallet.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Wallet {

@JsonKey(name: 'wallet_id') String get id; String get name; WalletKind get kind; bool get isPrimary; bool get archived; int get openingBalance; DateTime get openingBalanceAt; int get balance;
/// Create a copy of Wallet
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletCopyWith<Wallet> get copyWith => _$WalletCopyWithImpl<Wallet>(this as Wallet, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Wallet;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Wallet&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.isPrimary, _this.isPrimary) || other.isPrimary == _this.isPrimary)&&(identical(other.archived, _this.archived) || other.archived == _this.archived)&&(identical(other.openingBalance, _this.openingBalance) || other.openingBalance == _this.openingBalance)&&(identical(other.openingBalanceAt, _this.openingBalanceAt) || other.openingBalanceAt == _this.openingBalanceAt)&&(identical(other.balance, _this.balance) || other.balance == _this.balance));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Wallet;
  return Object.hash(runtimeType,_this.id,_this.name,_this.kind,_this.isPrimary,_this.archived,_this.openingBalance,_this.openingBalanceAt,_this.balance);
}

@override
String toString() {
  final _this = this as Wallet;
  return 'Wallet(id: ${_this.id}, name: ${_this.name}, kind: ${_this.kind}, isPrimary: ${_this.isPrimary}, archived: ${_this.archived}, openingBalance: ${_this.openingBalance}, openingBalanceAt: ${_this.openingBalanceAt}, balance: ${_this.balance})';
}


}

/// @nodoc
abstract mixin class $WalletCopyWith<$Res>  {
  factory $WalletCopyWith(Wallet value, $Res Function(Wallet) _then) = _$WalletCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'wallet_id') String id, String name, WalletKind kind, bool isPrimary, bool archived, int openingBalance, DateTime openingBalanceAt, int balance
});




}
/// @nodoc
class _$WalletCopyWithImpl<$Res>
    implements $WalletCopyWith<$Res> {
  _$WalletCopyWithImpl(this._self, this._then);

  final Wallet _self;
  final $Res Function(Wallet) _then;

/// Create a copy of Wallet
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? isPrimary = null,Object? archived = null,Object? openingBalance = null,Object? openingBalanceAt = null,Object? balance = null,}) {
  return _then(Wallet(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WalletKind,isPrimary: null == isPrimary ? _self.isPrimary : isPrimary // ignore: cast_nullable_to_non_nullable
as bool,archived: null == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as bool,openingBalance: null == openingBalance ? _self.openingBalance : openingBalance // ignore: cast_nullable_to_non_nullable
as int,openingBalanceAt: null == openingBalanceAt ? _self.openingBalanceAt : openingBalanceAt // ignore: cast_nullable_to_non_nullable
as DateTime,balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Wallet].
extension WalletPatterns on Wallet {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Wallet value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Wallet() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Wallet value)  $default,){
final _that = this;
switch (_that) {
case _Wallet():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Wallet value)?  $default,){
final _that = this;
switch (_that) {
case _Wallet() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'wallet_id')  String id,  String name,  WalletKind kind,  bool isPrimary,  bool archived,  int openingBalance,  DateTime openingBalanceAt,  int balance)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Wallet() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.isPrimary,_that.archived,_that.openingBalance,_that.openingBalanceAt,_that.balance);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'wallet_id')  String id,  String name,  WalletKind kind,  bool isPrimary,  bool archived,  int openingBalance,  DateTime openingBalanceAt,  int balance)  $default,) {final _that = this;
switch (_that) {
case _Wallet():
return $default(_that.id,_that.name,_that.kind,_that.isPrimary,_that.archived,_that.openingBalance,_that.openingBalanceAt,_that.balance);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'wallet_id')  String id,  String name,  WalletKind kind,  bool isPrimary,  bool archived,  int openingBalance,  DateTime openingBalanceAt,  int balance)?  $default,) {final _that = this;
switch (_that) {
case _Wallet() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.isPrimary,_that.archived,_that.openingBalance,_that.openingBalanceAt,_that.balance);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _Wallet implements Wallet {
  const _Wallet({@JsonKey(name: 'wallet_id') required this.id, required this.name, required this.kind, required this.isPrimary, required this.archived, required this.openingBalance, required this.openingBalanceAt, required this.balance});
  factory _Wallet.fromJson(Map<String, dynamic> json) => _$WalletFromJson(json);

@override@JsonKey(name: 'wallet_id') final  String id;
@override final  String name;
@override final  WalletKind kind;
@override final  bool isPrimary;
@override final  bool archived;
@override final  int openingBalance;
@override final  DateTime openingBalanceAt;
@override final  int balance;

/// Create a copy of Wallet
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletCopyWith<_Wallet> get copyWith => __$WalletCopyWithImpl<_Wallet>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Wallet&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.isPrimary, isPrimary) || other.isPrimary == isPrimary)&&(identical(other.archived, archived) || other.archived == archived)&&(identical(other.openingBalance, openingBalance) || other.openingBalance == openingBalance)&&(identical(other.openingBalanceAt, openingBalanceAt) || other.openingBalanceAt == openingBalanceAt)&&(identical(other.balance, balance) || other.balance == balance));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,kind,isPrimary,archived,openingBalance,openingBalanceAt,balance);
}

@override
String toString() {
    return 'Wallet(id: $id, name: $name, kind: $kind, isPrimary: $isPrimary, archived: $archived, openingBalance: $openingBalance, openingBalanceAt: $openingBalanceAt, balance: $balance)';
}


}

/// @nodoc
abstract mixin class _$WalletCopyWith<$Res> implements $WalletCopyWith<$Res> {
  factory _$WalletCopyWith(_Wallet value, $Res Function(_Wallet) _then) = __$WalletCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'wallet_id') String id, String name, WalletKind kind, bool isPrimary, bool archived, int openingBalance, DateTime openingBalanceAt, int balance
});




}
/// @nodoc
class __$WalletCopyWithImpl<$Res>
    implements _$WalletCopyWith<$Res> {
  __$WalletCopyWithImpl(this._self, this._then);

  final _Wallet _self;
  final $Res Function(_Wallet) _then;

/// Create a copy of Wallet
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? isPrimary = null,Object? archived = null,Object? openingBalance = null,Object? openingBalanceAt = null,Object? balance = null,}) {
  return _then(_Wallet(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WalletKind,isPrimary: null == isPrimary ? _self.isPrimary : isPrimary // ignore: cast_nullable_to_non_nullable
as bool,archived: null == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as bool,openingBalance: null == openingBalance ? _self.openingBalance : openingBalance // ignore: cast_nullable_to_non_nullable
as int,openingBalanceAt: null == openingBalanceAt ? _self.openingBalanceAt : openingBalanceAt // ignore: cast_nullable_to_non_nullable
as DateTime,balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$WalletDraft {

 String get name; WalletKind get kind; int get openingBalance; DateTime get openingBalanceAt;
/// Create a copy of WalletDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletDraftCopyWith<WalletDraft> get copyWith => _$WalletDraftCopyWithImpl<WalletDraft>(this as WalletDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WalletDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletDraft&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.openingBalance, _this.openingBalance) || other.openingBalance == _this.openingBalance)&&(identical(other.openingBalanceAt, _this.openingBalanceAt) || other.openingBalanceAt == _this.openingBalanceAt));
}


@override
int get hashCode {
  final _this = this as WalletDraft;
  return Object.hash(runtimeType,_this.name,_this.kind,_this.openingBalance,_this.openingBalanceAt);
}

@override
String toString() {
  final _this = this as WalletDraft;
  return 'WalletDraft(name: ${_this.name}, kind: ${_this.kind}, openingBalance: ${_this.openingBalance}, openingBalanceAt: ${_this.openingBalanceAt})';
}


}

/// @nodoc
abstract mixin class $WalletDraftCopyWith<$Res>  {
  factory $WalletDraftCopyWith(WalletDraft value, $Res Function(WalletDraft) _then) = _$WalletDraftCopyWithImpl;
@useResult
$Res call({
 String name, WalletKind kind, int openingBalance, DateTime openingBalanceAt
});




}
/// @nodoc
class _$WalletDraftCopyWithImpl<$Res>
    implements $WalletDraftCopyWith<$Res> {
  _$WalletDraftCopyWithImpl(this._self, this._then);

  final WalletDraft _self;
  final $Res Function(WalletDraft) _then;

/// Create a copy of WalletDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? kind = null,Object? openingBalance = null,Object? openingBalanceAt = null,}) {
  return _then(WalletDraft(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WalletKind,openingBalance: null == openingBalance ? _self.openingBalance : openingBalance // ignore: cast_nullable_to_non_nullable
as int,openingBalanceAt: null == openingBalanceAt ? _self.openingBalanceAt : openingBalanceAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletDraft].
extension WalletDraftPatterns on WalletDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletDraft value)  $default,){
final _that = this;
switch (_that) {
case _WalletDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletDraft value)?  $default,){
final _that = this;
switch (_that) {
case _WalletDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  WalletKind kind,  int openingBalance,  DateTime openingBalanceAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletDraft() when $default != null:
return $default(_that.name,_that.kind,_that.openingBalance,_that.openingBalanceAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  WalletKind kind,  int openingBalance,  DateTime openingBalanceAt)  $default,) {final _that = this;
switch (_that) {
case _WalletDraft():
return $default(_that.name,_that.kind,_that.openingBalance,_that.openingBalanceAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  WalletKind kind,  int openingBalance,  DateTime openingBalanceAt)?  $default,) {final _that = this;
switch (_that) {
case _WalletDraft() when $default != null:
return $default(_that.name,_that.kind,_that.openingBalance,_that.openingBalanceAt);case _:
  return null;

}
}

}

/// @nodoc


class _WalletDraft extends WalletDraft {
  const _WalletDraft({required this.name, required this.kind, required this.openingBalance, required this.openingBalanceAt}): super._();
  

@override final  String name;
@override final  WalletKind kind;
@override final  int openingBalance;
@override final  DateTime openingBalanceAt;

/// Create a copy of WalletDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletDraftCopyWith<_WalletDraft> get copyWith => __$WalletDraftCopyWithImpl<_WalletDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletDraft&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.openingBalance, openingBalance) || other.openingBalance == openingBalance)&&(identical(other.openingBalanceAt, openingBalanceAt) || other.openingBalanceAt == openingBalanceAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,kind,openingBalance,openingBalanceAt);
}

@override
String toString() {
    return 'WalletDraft(name: $name, kind: $kind, openingBalance: $openingBalance, openingBalanceAt: $openingBalanceAt)';
}


}

/// @nodoc
abstract mixin class _$WalletDraftCopyWith<$Res> implements $WalletDraftCopyWith<$Res> {
  factory _$WalletDraftCopyWith(_WalletDraft value, $Res Function(_WalletDraft) _then) = __$WalletDraftCopyWithImpl;
@override @useResult
$Res call({
 String name, WalletKind kind, int openingBalance, DateTime openingBalanceAt
});




}
/// @nodoc
class __$WalletDraftCopyWithImpl<$Res>
    implements _$WalletDraftCopyWith<$Res> {
  __$WalletDraftCopyWithImpl(this._self, this._then);

  final _WalletDraft _self;
  final $Res Function(_WalletDraft) _then;

/// Create a copy of WalletDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? kind = null,Object? openingBalance = null,Object? openingBalanceAt = null,}) {
  return _then(_WalletDraft(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WalletKind,openingBalance: null == openingBalance ? _self.openingBalance : openingBalance // ignore: cast_nullable_to_non_nullable
as int,openingBalanceAt: null == openingBalanceAt ? _self.openingBalanceAt : openingBalanceAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
