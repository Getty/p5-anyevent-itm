#!/usr/bin/env perl
use strict;
use warnings;
use Fcntl ();
use File::Temp qw( tempdir );
use Test::More;

# Where Fcntl has no O_NONBLOCK (MSWin32), the exported name croaks when it
# is called. Fake that before AnyEvent::ITM imports it.
BEGIN {
  no warnings 'redefine';
  *Fcntl::O_NONBLOCK = sub () {
    die "Your vendor has not defined Fcntl macro O_NONBLOCK, used at fake line 1\n";
  };
}

use AnyEvent::ITM;

my $dir = tempdir( CLEANUP => 1 );

# without the macro, handle() fails with its own sysopen error, not Fcntl's
eval { AnyEvent::ITM->handle( "$dir/missing", sub { } ) };
like( $@, qr/\Asysopen \Q$dir\E\/missing: No such file or directory at \Q$0\E line \d+/,
  'missing O_NONBLOCK: handle() croaks with the sysopen error' );
unlike( $@, qr/vendor/, 'missing O_NONBLOCK: no Fcntl error' );

# and a file that exists still opens and is read
SKIP: {
  skip 'handle() cannot watch a file on MSWin32: AnyEvent only watches sockets there', 2
    if $^O eq 'MSWin32';

  my $file = "$dir/stream.itm";
  open my $fh, '>:raw', $file or die "write $file: $!";
  print $fh "\x02ab";
  close $fh;

  my @packets;
  my $cv = AE::cv;
  my $guard = AE::timer 10, 0, sub { $cv->send('timeout') };
  my $handle = AnyEvent::ITM->handle( $file, sub { push @packets, $_[1] }, $cv );
  is( $cv->recv, 'EOF', 'missing O_NONBLOCK: a regular file is read to EOF' );
  is( scalar @packets, 1, 'missing O_NONBLOCK: the packet arrives' );
}

done_testing;
