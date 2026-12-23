// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'receipt_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReceiptItem {

/// Identifies the item on screen; never stored.
 int get key; String get name;/// In thousandths.
 int get quantity; int? get unitPrice;/// 0 for a free item, below 0 for a returned one.
 int get amount; String? get categoryId; bool get doubtful;
/// Create a copy of ReceiptItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReceiptItemCopyWith<ReceiptItem> get copyWith => _$ReceiptItemCopyWithImpl<ReceiptItem>(this as ReceiptItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReceiptItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReceiptItem&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.quantity, _this.quantity) || other.quantity == _this.quantity)&&(identical(other.unitPrice, _this.unitPrice) || other.unitPrice == _this.unitPrice)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.doubtful, _this.doubtful) || other.doubtful == _this.doubtful));
}


@override
int get hashCode {
  final _this = this as ReceiptItem;
  return Object.hash(runtimeType,_this.key,_this.name,_this.quantity,_this.unitPrice,_this.amount,_this.categoryId,_this.doubtful);
}

@override
String toString() {
  final _this = this as ReceiptItem;
  return 'ReceiptItem(key: ${_this.key}, name: ${_this.name}, quantity: ${_this.quantity}, unitPrice: ${_this.unitPrice}, amount: ${_this.amount}, categoryId: ${_this.categoryId}, doubtful: ${_this.doubtful})';
}


}

/// @nodoc
abstract mixin class $ReceiptItemCopyWith<$Res>  {
  factory $ReceiptItemCopyWith(ReceiptItem value, $Res Function(ReceiptItem) _then) = _$ReceiptItemCopyWithImpl;
@useResult
$Res call({
 int key, String name, int quantity, int? unitPrice, int amount, String? categoryId, bool doubtful
});




}
/// @nodoc
class _$ReceiptItemCopyWithImpl<$Res>
    implements $ReceiptItemCopyWith<$Res> {
  _$ReceiptItemCopyWithImpl(this._self, this._then);

  final ReceiptItem _self;
  final $Res Function(ReceiptItem) _then;

/// Create a copy of ReceiptItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? name = null,Object? quantity = null,Object? unitPrice = freezed,Object? amount = null,Object? categoryId = freezed,Object? doubtful = null,}) {
  return _then(ReceiptItem(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,unitPrice: freezed == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as int?,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,doubtful: null == doubtful ? _self.doubtful : doubtful // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ReceiptItem].
extension ReceiptItemPatterns on ReceiptItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReceiptItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReceiptItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReceiptItem value)  $default,){
final _that = this;
switch (_that) {
case _ReceiptItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReceiptItem value)?  $default,){
final _that = this;
switch (_that) {
case _ReceiptItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int key,  String name,  int quantity,  int? unitPrice,  int amount,  String? categoryId,  bool doubtful)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReceiptItem() when $default != null:
return $default(_that.key,_that.name,_that.quantity,_that.unitPrice,_that.amount,_that.categoryId,_that.doubtful);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int key,  String name,  int quantity,  int? unitPrice,  int amount,  String? categoryId,  bool doubtful)  $default,) {final _that = this;
switch (_that) {
case _ReceiptItem():
return $default(_that.key,_that.name,_that.quantity,_that.unitPrice,_that.amount,_that.categoryId,_that.doubtful);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int key,  String name,  int quantity,  int? unitPrice,  int amount,  String? categoryId,  bool doubtful)?  $default,) {final _that = this;
switch (_that) {
case _ReceiptItem() when $default != null:
return $default(_that.key,_that.name,_that.quantity,_that.unitPrice,_that.amount,_that.categoryId,_that.doubtful);case _:
  return null;

}
}

}

/// @nodoc


class _ReceiptItem extends ReceiptItem {
  const _ReceiptItem({required this.key, required this.name, required this.quantity, this.unitPrice, required this.amount, this.categoryId, this.doubtful = false}): super._();
  

/// Identifies the item on screen; never stored.
@override final  int key;
@override final  String name;
/// In thousandths.
@override final  int quantity;
@override final  int? unitPrice;
/// 0 for a free item, below 0 for a returned one.
@override final  int amount;
@override final  String? categoryId;
@override@JsonKey() final  bool doubtful;

/// Create a copy of ReceiptItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReceiptItemCopyWith<_ReceiptItem> get copyWith => __$ReceiptItemCopyWithImpl<_ReceiptItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReceiptItem&&(identical(other.key, key) || other.key == key)&&(identical(other.name, name) || other.name == name)&&(identical(other.quantity, quantity) || other.quantity == quantity)&&(identical(other.unitPrice, unitPrice) || other.unitPrice == unitPrice)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.doubtful, doubtful) || other.doubtful == doubtful));
}


@override
int get hashCode {
    return Object.hash(runtimeType,key,name,quantity,unitPrice,amount,categoryId,doubtful);
}

@override
String toString() {
    return 'ReceiptItem(key: $key, name: $name, quantity: $quantity, unitPrice: $unitPrice, amount: $amount, categoryId: $categoryId, doubtful: $doubtful)';
}


}

/// @nodoc
abstract mixin class _$ReceiptItemCopyWith<$Res> implements $ReceiptItemCopyWith<$Res> {
  factory _$ReceiptItemCopyWith(_ReceiptItem value, $Res Function(_ReceiptItem) _then) = __$ReceiptItemCopyWithImpl;
@override @useResult
$Res call({
 int key, String name, int quantity, int? unitPrice, int amount, String? categoryId, bool doubtful
});




}
/// @nodoc
class __$ReceiptItemCopyWithImpl<$Res>
    implements _$ReceiptItemCopyWith<$Res> {
  __$ReceiptItemCopyWithImpl(this._self, this._then);

  final _ReceiptItem _self;
  final $Res Function(_ReceiptItem) _then;

/// Create a copy of ReceiptItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? key = null,Object? name = null,Object? quantity = null,Object? unitPrice = freezed,Object? amount = null,Object? categoryId = freezed,Object? doubtful = null,}) {
  return _then(_ReceiptItem(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,unitPrice: freezed == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as int?,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,doubtful: null == doubtful ? _self.doubtful : doubtful // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$ReceiptDraft {

 String get merchant; DateTime get occurredAt; String? get walletId; List<ReceiptItem> get items; int get tax; int get service;/// Lowers the total; never below 0.
 int get discount;/// May be below 0.
 int get rounding;/// What the user paid.
 int? get total; String get note;/// The [difference] the user accepted with "Pakai total".
 int? get acceptedDifference; Set<Doubt> get doubts; bool get possibleDuplicate;
/// Create a copy of ReceiptDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReceiptDraftCopyWith<ReceiptDraft> get copyWith => _$ReceiptDraftCopyWithImpl<ReceiptDraft>(this as ReceiptDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReceiptDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReceiptDraft&&(identical(other.merchant, _this.merchant) || other.merchant == _this.merchant)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.walletId, _this.walletId) || other.walletId == _this.walletId)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.tax, _this.tax) || other.tax == _this.tax)&&(identical(other.service, _this.service) || other.service == _this.service)&&(identical(other.discount, _this.discount) || other.discount == _this.discount)&&(identical(other.rounding, _this.rounding) || other.rounding == _this.rounding)&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.acceptedDifference, _this.acceptedDifference) || other.acceptedDifference == _this.acceptedDifference)&&const DeepCollectionEquality().equals(other.doubts, _this.doubts)&&(identical(other.possibleDuplicate, _this.possibleDuplicate) || other.possibleDuplicate == _this.possibleDuplicate));
}


@override
int get hashCode {
  final _this = this as ReceiptDraft;
  return Object.hash(runtimeType,_this.merchant,_this.occurredAt,_this.walletId,const DeepCollectionEquality().hash(_this.items),_this.tax,_this.service,_this.discount,_this.rounding,_this.total,_this.note,_this.acceptedDifference,const DeepCollectionEquality().hash(_this.doubts),_this.possibleDuplicate);
}

@override
String toString() {
  final _this = this as ReceiptDraft;
  return 'ReceiptDraft(merchant: ${_this.merchant}, occurredAt: ${_this.occurredAt}, walletId: ${_this.walletId}, items: ${_this.items}, tax: ${_this.tax}, service: ${_this.service}, discount: ${_this.discount}, rounding: ${_this.rounding}, total: ${_this.total}, note: ${_this.note}, acceptedDifference: ${_this.acceptedDifference}, doubts: ${_this.doubts}, possibleDuplicate: ${_this.possibleDuplicate})';
}


}

/// @nodoc
abstract mixin class $ReceiptDraftCopyWith<$Res>  {
  factory $ReceiptDraftCopyWith(ReceiptDraft value, $Res Function(ReceiptDraft) _then) = _$ReceiptDraftCopyWithImpl;
@useResult
$Res call({
 String merchant, DateTime occurredAt, String? walletId, List<ReceiptItem> items, int tax, int service, int discount, int rounding, int? total, String note, int? acceptedDifference, Set<Doubt> doubts, bool possibleDuplicate
});




}
/// @nodoc
class _$ReceiptDraftCopyWithImpl<$Res>
    implements $ReceiptDraftCopyWith<$Res> {
  _$ReceiptDraftCopyWithImpl(this._self, this._then);

  final ReceiptDraft _self;
  final $Res Function(ReceiptDraft) _then;

/// Create a copy of ReceiptDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? merchant = null,Object? occurredAt = null,Object? walletId = freezed,Object? items = null,Object? tax = null,Object? service = null,Object? discount = null,Object? rounding = null,Object? total = freezed,Object? note = null,Object? acceptedDifference = freezed,Object? doubts = null,Object? possibleDuplicate = null,}) {
  return _then(ReceiptDraft(
merchant: null == merchant ? _self.merchant : merchant // ignore: cast_nullable_to_non_nullable
as String,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,walletId: freezed == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ReceiptItem>,tax: null == tax ? _self.tax : tax // ignore: cast_nullable_to_non_nullable
as int,service: null == service ? _self.service : service // ignore: cast_nullable_to_non_nullable
as int,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as int,rounding: null == rounding ? _self.rounding : rounding // ignore: cast_nullable_to_non_nullable
as int,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,acceptedDifference: freezed == acceptedDifference ? _self.acceptedDifference : acceptedDifference // ignore: cast_nullable_to_non_nullable
as int?,doubts: null == doubts ? _self.doubts : doubts // ignore: cast_nullable_to_non_nullable
as Set<Doubt>,possibleDuplicate: null == possibleDuplicate ? _self.possibleDuplicate : possibleDuplicate // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ReceiptDraft].
extension ReceiptDraftPatterns on ReceiptDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReceiptDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReceiptDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReceiptDraft value)  $default,){
final _that = this;
switch (_that) {
case _ReceiptDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReceiptDraft value)?  $default,){
final _that = this;
switch (_that) {
case _ReceiptDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String merchant,  DateTime occurredAt,  String? walletId,  List<ReceiptItem> items,  int tax,  int service,  int discount,  int rounding,  int? total,  String note,  int? acceptedDifference,  Set<Doubt> doubts,  bool possibleDuplicate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReceiptDraft() when $default != null:
return $default(_that.merchant,_that.occurredAt,_that.walletId,_that.items,_that.tax,_that.service,_that.discount,_that.rounding,_that.total,_that.note,_that.acceptedDifference,_that.doubts,_that.possibleDuplicate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String merchant,  DateTime occurredAt,  String? walletId,  List<ReceiptItem> items,  int tax,  int service,  int discount,  int rounding,  int? total,  String note,  int? acceptedDifference,  Set<Doubt> doubts,  bool possibleDuplicate)  $default,) {final _that = this;
switch (_that) {
case _ReceiptDraft():
return $default(_that.merchant,_that.occurredAt,_that.walletId,_that.items,_that.tax,_that.service,_that.discount,_that.rounding,_that.total,_that.note,_that.acceptedDifference,_that.doubts,_that.possibleDuplicate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String merchant,  DateTime occurredAt,  String? walletId,  List<ReceiptItem> items,  int tax,  int service,  int discount,  int rounding,  int? total,  String note,  int? acceptedDifference,  Set<Doubt> doubts,  bool possibleDuplicate)?  $default,) {final _that = this;
switch (_that) {
case _ReceiptDraft() when $default != null:
return $default(_that.merchant,_that.occurredAt,_that.walletId,_that.items,_that.tax,_that.service,_that.discount,_that.rounding,_that.total,_that.note,_that.acceptedDifference,_that.doubts,_that.possibleDuplicate);case _:
  return null;

}
}

}

/// @nodoc


class _ReceiptDraft extends ReceiptDraft {
  const _ReceiptDraft({this.merchant = '', required this.occurredAt, this.walletId, required  List<ReceiptItem> items, this.tax = 0, this.service = 0, this.discount = 0, this.rounding = 0, this.total, this.note = '', this.acceptedDifference,  Set<Doubt> doubts = const {}, this.possibleDuplicate = false}): _items = items,_doubts = doubts,super._();
  

@override@JsonKey() final  String merchant;
@override final  DateTime occurredAt;
@override final  String? walletId;
 final  List<ReceiptItem> _items;
@override List<ReceiptItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override@JsonKey() final  int tax;
@override@JsonKey() final  int service;
/// Lowers the total; never below 0.
@override@JsonKey() final  int discount;
/// May be below 0.
@override@JsonKey() final  int rounding;
/// What the user paid.
@override final  int? total;
@override@JsonKey() final  String note;
/// The [difference] the user accepted with "Pakai total".
@override final  int? acceptedDifference;
 final  Set<Doubt> _doubts;
@override@JsonKey() Set<Doubt> get doubts {
  if (_doubts is EqualUnmodifiableSetView) return _doubts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_doubts);
}

@override@JsonKey() final  bool possibleDuplicate;

/// Create a copy of ReceiptDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReceiptDraftCopyWith<_ReceiptDraft> get copyWith => __$ReceiptDraftCopyWithImpl<_ReceiptDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReceiptDraft&&(identical(other.merchant, merchant) || other.merchant == merchant)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.walletId, walletId) || other.walletId == walletId)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.tax, tax) || other.tax == tax)&&(identical(other.service, service) || other.service == service)&&(identical(other.discount, discount) || other.discount == discount)&&(identical(other.rounding, rounding) || other.rounding == rounding)&&(identical(other.total, total) || other.total == total)&&(identical(other.note, note) || other.note == note)&&(identical(other.acceptedDifference, acceptedDifference) || other.acceptedDifference == acceptedDifference)&&const DeepCollectionEquality().equals(other.doubts, _doubts)&&(identical(other.possibleDuplicate, possibleDuplicate) || other.possibleDuplicate == possibleDuplicate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,merchant,occurredAt,walletId,const DeepCollectionEquality().hash(_items),tax,service,discount,rounding,total,note,acceptedDifference,const DeepCollectionEquality().hash(_doubts),possibleDuplicate);
}

@override
String toString() {
    return 'ReceiptDraft(merchant: $merchant, occurredAt: $occurredAt, walletId: $walletId, items: $items, tax: $tax, service: $service, discount: $discount, rounding: $rounding, total: $total, note: $note, acceptedDifference: $acceptedDifference, doubts: $doubts, possibleDuplicate: $possibleDuplicate)';
}


}

/// @nodoc
abstract mixin class _$ReceiptDraftCopyWith<$Res> implements $ReceiptDraftCopyWith<$Res> {
  factory _$ReceiptDraftCopyWith(_ReceiptDraft value, $Res Function(_ReceiptDraft) _then) = __$ReceiptDraftCopyWithImpl;
@override @useResult
$Res call({
 String merchant, DateTime occurredAt, String? walletId, List<ReceiptItem> items, int tax, int service, int discount, int rounding, int? total, String note, int? acceptedDifference, Set<Doubt> doubts, bool possibleDuplicate
});




}
/// @nodoc
class __$ReceiptDraftCopyWithImpl<$Res>
    implements _$ReceiptDraftCopyWith<$Res> {
  __$ReceiptDraftCopyWithImpl(this._self, this._then);

  final _ReceiptDraft _self;
  final $Res Function(_ReceiptDraft) _then;

/// Create a copy of ReceiptDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? merchant = null,Object? occurredAt = null,Object? walletId = freezed,Object? items = null,Object? tax = null,Object? service = null,Object? discount = null,Object? rounding = null,Object? total = freezed,Object? note = null,Object? acceptedDifference = freezed,Object? doubts = null,Object? possibleDuplicate = null,}) {
  return _then(_ReceiptDraft(
merchant: null == merchant ? _self.merchant : merchant // ignore: cast_nullable_to_non_nullable
as String,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,walletId: freezed == walletId ? _self.walletId : walletId // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ReceiptItem>,tax: null == tax ? _self.tax : tax // ignore: cast_nullable_to_non_nullable
as int,service: null == service ? _self.service : service // ignore: cast_nullable_to_non_nullable
as int,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as int,rounding: null == rounding ? _self.rounding : rounding // ignore: cast_nullable_to_non_nullable
as int,total: freezed == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int?,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,acceptedDifference: freezed == acceptedDifference ? _self.acceptedDifference : acceptedDifference // ignore: cast_nullable_to_non_nullable
as int?,doubts: null == doubts ? _self._doubts : doubts // ignore: cast_nullable_to_non_nullable
as Set<Doubt>,possibleDuplicate: null == possibleDuplicate ? _self.possibleDuplicate : possibleDuplicate // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
