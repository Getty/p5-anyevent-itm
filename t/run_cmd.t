#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use AnyEvent;
use AnyEvent::ITM;

sub run_and_wait {
  my @cmd = @_;
  my $cmd = AnyEvent::ITM->run_cmd(@cmd);    # stays in scope while we wait
  my $guard = AE::timer 10, 0, sub { $cmd->{cv}->send('timeout') };
  my $got = $cmd->{cv}->recv;
  return ( $cmd, $got );
}

ok( AnyEvent::ITM->can('run_cmd'),  'run_cmd is public' );
ok( AnyEvent::ITM->can('print_ts'), 'print_ts is public' );

SKIP: {
  skip 'the commands need sh, not available on MSWin32', 7 if $^O eq 'MSWin32';

  my ( $cmd, $got );
  ( $cmd, $got ) = run_and_wait( 'sh', '-c', 'exit 3' );
  is( $got, 3, 'cv receives the exit code' );
  is( $cmd->{exit_code}, 3, 'exit_code is set' );
  ok( !exists $cmd->{signal}, 'no signal after a normal exit' );

  ( $cmd, $got ) = run_and_wait( 'sh', '-c', 'exit 0' );
  is( $cmd->{exit_code}, 0, 'exit_code 0 for success' );
  ok( !exists $cmd->{signal}, 'no signal after success' );

  ( $cmd, $got ) = run_and_wait( 'sh', '-c', 'kill -TERM $$' );
  is( $cmd->{signal}, 15, 'signal is reported for a killed command' );
  is( $cmd->{exit_code}, 0, 'exit_code is 0 when a signal ended it' );
}

{
  my $out = q{};
  open my $save, '>&', \*STDOUT or die "dup: $!";
  close STDOUT;
  open STDOUT, '>', \$out or die "redirect: $!";
  AnyEvent::ITM::print_ts( '>', "hello\n" );
  close STDOUT;
  open STDOUT, '>&', $save or die "restore: $!";
  like( $out, qr/\A\d{4}-\d\d-\d\d \d\d:\d\d:\d\d > hello\n\z/, 'print_ts line format' );
}

# a last line without a newline is printed, not lost, once the command ended
SKIP: {
  skip 'the command needs sh, not available on MSWin32', 2 if $^O eq 'MSWin32';

    sub capture_run {
      my @cmd = @_;
      my ( $out, $err ) = ( q{}, q{} );
      open my $save_out, '>&', \*STDOUT or die "dup: $!";
      open my $save_err, '>&', \*STDERR or die "dup: $!";
      close STDOUT;
      close STDERR;
      open STDOUT, '>', \$out or die "redirect: $!";
      open STDERR, '>', \$err or die "redirect: $!";
      my $cmd = AnyEvent::ITM->run_cmd(@cmd);
      my $guard = AE::timer 10, 0, sub { $cmd->{cv}->send('timeout') };
      $cmd->{cv}->recv;
      my $w = AE::cv;
      my $settle = AE::timer 0.5, 0, sub { $w->send };
      $w->recv;
      close STDOUT;
      close STDERR;
      open STDOUT, '>&', $save_out or die "restore: $!";
      open STDERR, '>&', $save_err or die "restore: $!";
      return ( $out, $err );
    }

    my ( $out, $err ) = capture_run( 'sh', '-c', 'printf one; printf "two\nthree" >&2' );
    like( $out, qr/\A\d{4}-\d\d-\d\d \d\d:\d\d:\d\d > one\n\z/, 'unterminated stdout line is printed' );
    like( $err, qr/ 2> two\n.* 2> three\n\z/s, 'unterminated stderr line is printed after the complete one' );
}

{
  my @warn;
  local $SIG{__WARN__} = sub { push @warn, @_ };
  open my $save, '>&', \*STDOUT or die "dup: $!";
  my $out = q{};
  close STDOUT;
  open STDOUT, '>', \$out or die "redirect: $!";
  AnyEvent::ITM::print_ts( '>', undef );
  close STDOUT;
  open STDOUT, '>&', $save or die "restore: $!";
  like( $out, qr/ > \n\z/, 'print_ts prints an empty line for undef' );
  is( scalar @warn, 0, 'print_ts(undef) raises no warning' ) or diag(@warn);
}

eval { AnyEvent::ITM->run_cmd() };
like( $@, qr/no command/, 'run_cmd without a command dies' );

done_testing;
