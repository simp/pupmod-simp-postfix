require 'spec_helper_acceptance'

test_name 'postfix::root_mail_alias'

describe 'postfix::root_mail_alias' do
  let(:alias_file) { '/etc/profile.d/simp_postfix_root_mail_alias.sh' }
  let(:hieradata) do
    {
      'simp_options::pki::source' => '/etc/pki/simp-testing/pki/',
    }
  end

  def manifest(value)
    "class { 'postfix': root_mail_alias => '#{value}' }"
  end

  def root_alias(host)
    on(host, %(bash -ic 'alias mail' 2>/dev/null), accept_all_exit_codes: true).stdout
  end

  hosts.each do |host|
    context "on #{host}" do
      it 'sets the alias for root without editing /root/.bashrc' do
        set_hieradata_on(host, hieradata)
        # Simulate a node upgraded from a version that edited /root/.bashrc
        on(host, %(echo 'alias mail="mutt"' >> /root/.bashrc))
        apply_manifest_on(host, manifest('present'), catch_failures: true)
        apply_manifest_on(host, manifest('present'), catch_changes: true)

        expect(file_exists_on(host, alias_file)).to be true
        expect(root_alias(host)).to include("mail='mutt'")
      end

      it 'does not set the alias for other users' do
        on(host, 'id alias_test_user || useradd -m alias_test_user')
        result = on(host, %(runuser -l alias_test_user -c "bash -ic 'alias mail'"), accept_all_exit_codes: true)
        expect(result.stdout).not_to include('mutt')
      end

      it 'leaves everything in place when unmanaged' do
        apply_manifest_on(host, manifest('unmanaged'), catch_changes: true)
        expect(file_exists_on(host, alias_file)).to be true
      end

      it 'removes the alias file and the old /root/.bashrc line when absent' do
        apply_manifest_on(host, manifest('absent'), catch_failures: true)
        apply_manifest_on(host, manifest('absent'), catch_changes: true)

        expect(file_exists_on(host, alias_file)).to be false
        on(host, %(grep -E '^\\s*alias\\s+mail=' /root/.bashrc), acceptable_exit_codes: [1])
        expect(root_alias(host)).not_to include('mutt')
      end
    end
  end
end
