/// Semantic icon tokens mapped to native SF Symbols on iOS and Material Icons
/// on Android.
enum NativeIconToken {
  /// Plus / add icon.
  add,

  /// Forward directional arrow icon.
  arrowForward,

  /// Back directional arrow icon.
  arrowBack,

  /// Checkmark icon.
  check,

  /// Close / dismiss icon.
  close,

  /// Trash / delete icon.
  delete,

  /// Edit / pencil icon.
  edit,

  /// Filled heart / favorite icon.
  favorite,

  /// Home destination icon.
  home,

  /// Information icon.
  info,

  /// Mail / envelope icon.
  mail,

  /// Menu / hamburger icon.
  menu,

  /// Overflow / more actions icon.
  moreVert,

  /// Notifications bell icon.
  notifications,

  /// Person / profile icon.
  person,

  /// Play media icon.
  play,

  /// Refresh / reload icon.
  refresh,

  /// Search magnifying glass icon.
  search,

  /// Settings gear icon.
  settings,

  /// Share sheet icon.
  share,

  /// Star rating icon.
  star,

  /// Warning triangle icon.
  warning,

  /// Back chevron icon.
  chevronBack,

  /// Forward chevron icon.
  chevronForward,

  /// Up chevron icon.
  chevronUp,

  /// Down chevron icon.
  chevronDown,

  /// Circled plus icon.
  addCircle,

  /// Circled checkmark icon.
  checkCircle,

  /// Account circle icon.
  account,

  /// Calendar icon.
  calendar,

  /// Phone icon.
  phone,

  /// Padlock icon.
  lock,

  /// Map pin icon.
  location,

  /// Send icon.
  send,

  /// Shopping cart icon.
  cart,

  /// Thumbs up icon.
  like,

  /// Bulleted list icon.
  list,

  /// Leave or sign out icon.
  logout,

  /// Wrench icon.
  tools,

  /// Smiling face icon.
  face,

  /// Outlined heart icon.
  favoriteOutline,
}

/// Position of an icon relative to the label inside a button.
enum NativeButtonIconPosition {
  /// Place the icon before the label in ambient layout direction.
  leading,

  /// Place the icon after the label in ambient layout direction.
  trailing,
}

/// Semantic font weight mapped to platform typography weights.
enum NativeFontWeight {
  /// Ultra-light weight (`w100`).
  ultraLight,

  /// Thin weight (`w200`).
  thin,

  /// Light weight (`w300`).
  light,

  /// Regular weight (`w400`).
  regular,

  /// Medium weight (`w500`).
  medium,

  /// Semibold weight (`w600`).
  semibold,

  /// Bold weight (`w700`).
  bold,

  /// Heavy weight (`w800`).
  heavy,

  /// Black weight (`w900`).
  black,
}
