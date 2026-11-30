# root user postfix Configuration class called from postfix::config.
#
class postfix::config::root {
  assert_private()

  # Since we're using Maildir's set up root's mail alias to be mutt and set
  # up the mutt configuration to read the Maildir in root's home directory.
  unless $postfix::root_mail_alias == 'unmanaged' {
    $_alias_ensure = $postfix::root_mail_alias ? {
      true    => 'present',
      default => 'absent',
    }

    file_line { '/root/.bashrc':
      ensure => $_alias_ensure,
      path   => '/root/.bashrc',
      line   => 'alias mail="mutt"',
    }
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
