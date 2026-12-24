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
# Verifies that 'move position' with ppt values is relative to the output the
# window is on, while px values are coordinates across all outputs.
# Ticket: #3902
# Bug still in: 4.25-30-g8a97b0fe
use i3test i3_config => <<EOT;
# i3 config file (v4)
font -misc-fixed-medium-r-normal--13-120-75-75-C-70-iso10646-1

fake-outputs 1000x800+0+0,1200x600+1000+0,1000x500+0+800

workspace first output fake-0
workspace right output fake-1
workspace below output fake-2

for_window [class="^ppt\$"] floating enable, move position 10 ppt 20 ppt
EOT

sub position_is {
    my ($ws, $x, $y, $msg) = @_;
    local $Test::Builder::Level = $Test::Builder::Level + 1;

    my @positions = map { "$_->{rect}->{x},$_->{rect}->{y}" } @{get_ws($ws)->{floating_nodes}};
    is("@positions", "$x,$y", "$ws output: $msg");
}

my %ppt_position = (
    first => [100, 160],
    right => [1000 + 120, 120],
    below => [100, 800 + 100],
);

# The same ppt values on every output
for my $ws (qw(first right below)) {
    cmd "workspace $ws";
    open_floating_window(rect => [0, 0, 100, 100]);

    cmd 'move position 10 ppt 20 ppt';
    position_is($ws, @{$ppt_position{$ws}}, 'ppt is relative to the output');

    cmd 'move position 10 ppt 20 ppt';
    position_is($ws, @{$ppt_position{$ws}}, 'repeating the move keeps the position');

    kill_all_windows;

    open_window(wm_class => 'ppt', rect => [0, 0, 100, 100]);
    position_is($ws, @{$ppt_position{$ws}}, 'ppt works in for_window');

    kill_all_windows;
}

# Negative, mixed and px values
cmd 'workspace right';
open_floating_window(rect => [0, 0, 200, 100]);

cmd 'move position -1 ppt -1 ppt';
position_is('right', 1000 - 12, -6, 'negative ppt places the window partially outside');

cmd 'move position 1300 px 50 ppt';
position_is('right', 1300, 300, 'each axis is interpreted according to its own unit');

cmd 'move position 50 px 60 px';
position_is('first', 50, 60, 'px is not relative to the output');

done_testing;
