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
# Verifies that i3 forgets the minimum size of a window when the client
# updates WM_NORMAL_HINTS without the PMinSize flag. Wine does this when a
# window that covered the whole output becomes resizable.
#
use i3test i3_config => <<EOT;
font -misc-fixed-medium-r-normal--13-120-75-75-C-70-iso10646-1

default_floating_border none
EOT
use X11::XCB qw/PROP_MODE_REPLACE/;

my $P_MIN_SIZE = 16;

sub set_normal_hints {
    my ($window, $flags, $min_width, $min_height) = @_;
    my $hints = pack('L18', $flags, 0, 0, 0, 0, $min_width, $min_height, (0) x 11);
    $x->change_property(
        PROP_MODE_REPLACE,
        $window->id,
        $x->atom(name => 'WM_NORMAL_HINTS')->id,
        $x->atom(name => 'WM_SIZE_HINTS')->id,
        32,
        18,
        $hints,
    );
    $x->flush;
    sync_with_i3;
}

fresh_workspace;

my $window = open_floating_window(
    rect => [0, 0, 400, 300],
    before_map => sub { set_normal_hints(shift, $P_MIN_SIZE, 400, 300) },
);

cmd 'resize set 200 px 150 px';
sync_with_i3;
is($window->rect->width, 400, 'width is held at the minimum width');
is($window->rect->height, 300, 'height is held at the minimum height');

set_normal_hints($window, 0, 0, 0);

cmd 'resize set 200 px 150 px';
sync_with_i3;
is($window->rect->width, 200, 'width can go below the old minimum width');
is($window->rect->height, 150, 'height can go below the old minimum height');

done_testing;
