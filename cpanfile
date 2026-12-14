requires 'perl', '5.008';
requires 'AnyEvent', '7.17';
requires 'Carp';
requires 'Fcntl';
requires 'ITM', '0.200';

on test => sub {
  requires 'Test::More', '0.96';
};

on develop => sub {
  requires 'PAR::Packer';
  requires 'Perl::Critic';
  requires 'Test::Perl::Critic';
};
