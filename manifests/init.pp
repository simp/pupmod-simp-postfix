# Set up the postfix mail server.
# This also aliases 'mail' to 'mutt' for root.
#
# @param main_cf_hash
#   Hash of main.cf configuration parameters
#   - Is a deep merge of hieradata and data-in-module settings.
#   - For backward compatibility, all main.cf settings already set
#     from other sources in this module (`$inet_procotols` and
#     numerous `postfix::server parameters`) **CANNOT** be also set
#     in `$main_cf_hash`.  Otherwise, the catalog will fail to
#     compile because of  duplicate `postfix_main_cf` resource
#     declarations.
#
# @param enable_server
#   Whether or not to enable the *externally facing* server.
#
# @param postfix_ensure String to pass to the `postfix` package ensure attribute
#
# @param mutt_ensure String to pass to the `mutt` package ensure attribute
#
# @param root_mail_alias
#   Whether to manage the `alias mail="mutt"` line in `/root/.bashrc`.
#
#   * `true` adds the line when it is missing.
#   * `false` removes it.
#   * `'unmanaged'` leaves `/root/.bashrc` alone. Set this when
#     a `File` resource in the catalog manages the content of
#     `/root/.bashrc`, since the line would otherwise be re-added on every
#     run.
#
# @param inet_protocols
#   The protocols to use when enabling the service
#
# @param aliases
#   Hash of alias key/value pairs that can be set in hieradata
#   Example:
#     ---
#     postfix::aliases:
#       'root': 'system.administrator@mail.mil'
#       'foo.bar': 'fbar, fbar@example.com'
#
# @author https://github.com/simp/pupmod-simp-postfix/graphs/contributors
#
class postfix (
  Hash                   $main_cf_hash,  # Set in module data
  Boolean                $enable_server  = false,
  String                 $postfix_ensure = simplib::lookup('simp_options::package_ensure', { 'default_value' => 'installed' }),
  String                 $mutt_ensure    = simplib::lookup('simp_options::package_ensure', { 'default_value' => 'installed' }),
  Variant[Boolean, Enum['unmanaged']] $root_mail_alias = true,
  Postfix::InetProtocols $inet_protocols = fact('ipv6_enabled') ? { true => ['all'], default => ['ipv4'] },
  Optional[Hash]         $aliases,
) {
  include 'postfix::install'
  include 'postfix::config'
  include 'postfix::service'

  Class['postfix::install']
  -> Class['postfix::config']
  ~> Class['postfix::service']

  if $enable_server {
    include 'postfix::server'
    Class['postfix::server']
    ~> Class['postfix::service']
  }

  $aliases.each | $key, $value| {
    postfix::alias { $key:
      values => $value,
    }
  }
}
