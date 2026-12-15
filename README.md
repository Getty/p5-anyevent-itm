# AnyEvent::ITM

Reads ITM/SWO instrumentation trace streams of ARM Cortex-M targets inside an
[AnyEvent](https://metacpan.org/pod/AnyEvent) event loop. It is a thin layer
on top of the [ITM](https://metacpan.org/pod/ITM) distribution, which
decodes the wire format: this one frames packets out of a byte stream and
hands them to a callback.

## Installation

    cpanm AnyEvent::ITM

It needs perl 5.8 or newer, AnyEvent and ITM. From a checkout:

    cpanm --installdeps .
    prove -lr t/

## Example

```perl
use AnyEvent;
use AnyEvent::ITM;

my $cv = AE::cv;
AnyEvent::ITM->handle( '/dev/ttyACM0', sub {
  my ( $handle, $itm ) = @_;
  print $itm->payload if ref($itm) eq 'ITM::Instrumentation';
}, $cv );
warn $cv->recv;    # "EOF", or "$fatal: $message" on a read error
```

Loading the module registers the `itm` read type with `AnyEvent::Handle`;
`$handle->push_read( itm => $callback )` consumes exactly one packet per call
and never a partial one.

## What is in it

- `AnyEvent::ITM->handle($file, $callback, $cv)` - opens a file, fifo or
  character device non-blocking and calls `$callback->($handle, $itm)` per
  packet
- `AnyEvent::ITM->run_cmd(@command)` - runs a command alongside and prints its
  output as timestamped lines
- `AnyEvent::ITM::print_ts($label, $line)` - prints one timestamped line

## Programs

- `itm_read_simple` - prints the instrumentation payloads of a file, fifo or
  device as timestamped lines (`2026-12-15 10:31:07 > hello`), optionally
  running a command such as openocd alongside
- `itm_read_nocolor` - the same reader under its second name

```
itm_read_simple openocd.itmlog openocd -f board.cfg
```

Exit code 0 when the stream ended, 255 without a file name, otherwise the
errno of a failed open.

## Documentation

The POD is the reference: `perldoc AnyEvent::ITM`, `perldoc itm_read_simple`.

## Support

IRC: `#hardware` on irc.perl.org.

## License

This software is copyright (c) 2015 by Torsten Raudssus. It is free software;
you can redistribute it and/or modify it under the same terms as the Perl 5
programming language system itself.
