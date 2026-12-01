#!perl
# vim:ts=4:sw=4:expandtab
#
# Please read the following documents before working on tests:
# • https://build.i3wm.org/docs/testsuite.html
#   (or docs/testsuite)
#
# • https://build.i3wm.org/docs/lib-i3test.html
#   (alternatively: perldoc ./testcases/lib/i3test.pm)
#
# • https://build.i3wm.org/docs/ipc.html
#   (or docs/ipc)
#
# • https://i3wm.org/downloads/modern_perl_a4.pdf
#   (unless you are already familiar with Perl)
#
# Test that i3 does not crash when a client claims a huge IPC payload,
# but instead drops the connection without allocating it.
use i3test;
use IO::Socket::UNIX;
use IO::Select;

my $sock = IO::Socket::UNIX->new(Peer => get_socket_path());
ok(defined($sock), 'connected to i3');
my $magic = "i3-ipc";

# Claim a 1 GiB payload, but send only 1 byte of it.
my $message = $magic . pack("LL", 0x40000000, 0) . "\x00";
print $sock $message;

# i3 should close the connection instead of allocating 1 GiB.
my $s = IO::Select->new($sock);
my $reached_eof = 0;
while ($s->can_read(0.05)) {
    if (read($sock, my $buffer, 100) == 0) {
        $reached_eof = 1;
        last;
    }
}
ok($reached_eof, 'oversized message caused i3 to close the connection');
close $sock;

# i3 must be alive and answer an IPC request.
my $i3 = i3(get_socket_path());
$i3->connect->recv;
my $version = $i3->message(7, "")->recv;   # I3_IPC_MESSAGE_TYPE_GET_VERSION
is($version->{major}, 4, 'i3 still answers after oversized message');

done_testing;
