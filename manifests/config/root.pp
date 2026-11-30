# root user postfix Configuration class called from postfix::config.
#
class postfix::config::root {
  assert_private()

  # Since we're using Maildir's set up root's mail alias to be mutt and set
  # up the mutt configuration to read the Maildir in root's home directory.
  #
  # The alias lives in a profile.d drop-in rather than in /root/.bashrc, so
  # it never conflicts with a site that manages /root/.bashrc itself.
  $_alias_file = '/etc/profile.d/simp_postfix_root_mail_alias.sh'

  case $postfix::root_mail_alias {
    'present': {
      file { $_alias_file:
        ensure  => 'file',
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => @(ALIAS),
          # This file is managed by Puppet (postfix::root_mail_alias)
          if [ "$EUID" -eq 0 ]; then
            alias mail="mutt"
          fi
          | ALIAS
      }
    }
    'absent': {
      file { $_alias_file:
        ensure => 'absent',
      }

      # Versions before 7.3.0 put the alias in /root/.bashrc
      file_line { 'postfix_root_mail_alias':
        ensure            => 'absent',
        path              => '/root/.bashrc',
        line              => 'alias mail="mutt"',
        match             => '^\s*alias\s+mail=["\']?mutt["\']?\s*$',
        match_for_absence => true,
        multiple          => true,
      }
    }
    default: {}
  }

  $_muttrc_content = @(MUTTRC)
    set mbox_type="Maildir"
    set folder="~/Maildir"
    set mask="!^\\.[^.]"
    set mbox="~/Maildir"
    set record="+.Sent"
    set postponed="+.Drafts"
    set spoolfile="/var/spool/mail/root"
    mailboxes `echo -n "+ "; find ~/Maildir -type d -name ".*" -printf "+'%f' "`
    | MUTTRC

  file { '/root/.muttrc':
    owner   => 'root',
    group   => 'root',
    mode    => '0600',
    replace => false,
    content => $_muttrc_content
  }
}
