#!/usr/bin/env perl
# Makes this repository's copy from a checkout of the archive it is taken from,
# and lays the corrections over it where a checkout of them is given.
#
#   perl tools/select.pl <archive checkout> <this repository> <archive commit>
#   perl tools/select.pl <archive checkout> <this repository> <archive commit> \
#        <corrections checkout> <corrections commit> <the commit the corrections start from>
#
# Both checkouts are to have their files as git holds them: core.autocrlf false.
#
# A directory of the archive is kept where everything in it, and in every
# library it links, says the same thing:
#   - every licence block of its Fortran files says the MIT license,
#   - every routine has such a block,
#   - every author block names John Burkardt and nothing else: not another
#     author, and not "version by John Burkardt", which says there was an
#     original,
#   - the word "copyright" does not appear,
#   - its page, NAME/NAME.html, says the code and data files on it are under the MIT license,
#   - it is not an algorithm of a journal by its name, tomsNNN or asaNNN,
#   - it is not named below as holding writing of other authors beside its
#     code, which no statement of the codes' author can license.
# Each kept file is copied byte for byte. A file that is not text (a picture), or
# is over ten megabytes, is left out and listed. MANIFEST.tsv records every file kept,
# SELECTION.tsv what was found of every directory, kept or not.
#
# A correction is taken for a kept file only: the file as the corrections have
# it at their commit, after a check that the archive's file is the one the
# corrections started from. CORRECTED.tsv lists each such file with the commits
# of the corrections that changed it.
use strict; use warnings; use Digest::SHA; use File::Path qw(make_path remove_tree); use File::Copy qw(copy);
my ($root, $out, $commit, $fixes, $fixed, $base) = @ARGV;
die "usage: select.pl <archive> <repository> <commit> [<corrections> <commit> <base commit>]\n"
  unless $commit && -d $root && -d $out && (!$fixes || (-d $fixes && $fixed && $base));
opendir my $d, $root or die; my @dirs = sort grep { -d "$root/$_" && !/^\./ } readdir $d; closedir $d;
# Directories left out by name: the code in each is its author's, and the
# texts beside it are other people's.
my %others = map { $_ => 1 } qw(quotes);
my %info;
for my $dir (@dirs) {
  my @files = map { glob("$root/$dir/*.$_") } qw(f90 f F90 h inc);
  my %lic; my %auth; my $routines = 0; my $blocks = 0; my $copy = 0; my $version = 0; my @libs;
  for my $f (@files) {
    open my $h, '<', $f or next; my @l = <$h>; close $h; s/\r?\n\z// for @l;
    for my $i (0 .. $#l) {
      $routines++ if $l[$i] !~ /^\s*(!|end\b)/i
        && $l[$i] =~ /^\s*(?:(?:recursive|pure|elemental|integer|real|double\s+precision|complex|logical|character)\b[^!'"=]*?\s+)?(?:subroutine|function|program|module(?!\s+procedure))\s+\w+/i;
      $copy++ if $l[$i] =~ /copyright/i;
      next unless $l[$i] =~ /^!\s*(Licensing|Authors?):/i;
      my $what = lc $1; my @body;
      for my $j ($i + 1 .. $i + 14) {
        last if $j > $#l || $l[$j] !~ /^!/;
        if ($l[$j] =~ /^!\s*$/) { next unless @body; last; }
        last if $l[$j] =~ /^!\s{0,3}\w[\w ]*:\s*$/;
        (my $t = $l[$j]) =~ s/^!\s*//; $t =~ s/\s+$//; push @body, $t;
      }
      if ($what eq 'licensing') {
        $blocks++; my $t = lc join ' ', @body;
        $lic{ $t =~ /mit license/ ? 'MIT' : $t =~ /lgpl/ ? 'LGPL' : $t =~ /gpl/ ? 'GPL' : 'other' }++;
      } else {
        for my $a (@body) { $a =~ s/[.,]$//;
          next if $a =~ /^John Burkardt$/i;
          if ($a =~ /\b(?:version|implementation|modifications)\b.*\bJohn Burkardt$/i && $a !~ /^Original/i) { $version++; next; }
          $auth{$a}++; }
      }
    }
  }
  my $page = 'none';
  if (open my $h, '<', "$root/$dir/$dir.html") { local $/; my $s = <$h>; close $h; $s =~ s/\s+/ /g;
    $page = $s =~ /Licensing:.{0,200}?distributed under the MIT license/i ? 'MIT' : $s =~ /Licensing:/i ? 'other' : 'unsaid'; }
  # What it links: the libraries its script names, as an object file or by -l,
  # and for NAME_test the library NAME, whether the script says so or not.
  { my %u; (my $lib = $dir) =~ s/_test$//; $u{$lib}++ if $lib ne $dir && -d "$root/$lib";
    if (open my $h, '<', "$root/$dir/$dir.sh") { local $/; my $s = <$h>; close $h;
      $u{$1}++ while $s =~ m{/lib/(\w+)\.o}g;
      while ($s =~ m{\s-l(\w+)}g) { $u{$1}++ if -d "$root/$1"; } }
    @libs = sort grep { $_ ne $dir } keys %u; }
  $info{$dir} = { files => scalar(@files), routines => $routines, blocks => $blocks, lic => \%lic, auth => \%auth, copy => $copy,
    version => $version, libs => \@libs, page => $page };
}
# What a directory says of itself: kept, or the first reason it is not.
sub own { my $i = $info{$_[0]} or return 'not in the archive'; return 'no Fortran file' unless $i->{files};
  my @k = keys %{ $i->{lic} };
  return 'a licence other than MIT' if grep { $_ ne 'MIT' } @k;
  return 'no licence block' unless @k;
  return 'an algorithm of a journal' if $_[0] =~ /^(?:toms|asa)\d/;
  return 'writing of other authors beside the code' if $others{$_[0]};
  return 'another author named' if %{ $i->{auth} };
  return 'a version of another work' if $i->{version};
  return 'the word copyright' if $i->{copy};
  return 'a routine with no licence block' if $i->{blocks} < $i->{routines};
  return 'its page does not say MIT' if $i->{page} ne 'MIT';
  return 'kept'; }
my %verdict;
for my $dir (@dirs) { my $v = own($dir);
  if ($v eq 'kept') { for my $lib (@{ $info{$dir}{libs} }) { my $lv = own($lib); if ($lv ne 'kept') { $v = "links $lib: $lv"; last; } } }
  $verdict{$dir} = $v; }
my @kept = grep { $verdict{$_} eq 'kept' } @dirs;

# The corrections: each file they changed, with the commits that changed it.
my %corrected;
if ($fixes) {
  for my $path (split /\n/, `git -C "$fixes" diff --name-only --diff-filter=M $base $fixed`) {
    my ($dir) = $path =~ m{^([^/]+)/} or next; next unless ($verdict{$dir} // '') eq 'kept';
    $corrected{$path} = join ' ', reverse split /\n/, `git -C "$fixes" log --format=%h $base..$fixed -- "$path"`;
  }
}
sub read_bytes { open my $h, '<', $_[0] or die "$_[0]: $!"; binmode $h; local $/; my $s = <$h>; close $h; $s }

# The directories of an earlier run go first, so that one no longer kept does not stay.
if (open my $h, '<', "$out/MANIFEST.tsv") { my %old; while (<$h>) { $old{$1}++ if m{^([^/\t]+)/}; } close $h; remove_tree("$out/$_") for grep { -d "$out/$_" } keys %old; }
open my $m, '>', "$out/MANIFEST.tsv" or die; binmode $m; print $m "path\tbytes\tsha256\tas\n";
open my $s, '>', "$out/SELECTION.tsv" or die; binmode $s; print $s "directory\tverdict\tfortran files\troutines\tlicence blocks\tpage\tleft out\n";
my ($nfiles, $nleft, $nfixed) = (0, 0, 0);
for my $dir (@dirs) {
  my @left;
  if ($verdict{$dir} eq 'kept') {
    make_path("$out/$dir"); opendir my $h, "$root/$dir" or die; my @f = sort grep { -f "$root/$dir/$_" } readdir $h; closedir $h;
    for my $f (@f) { my $p = "$root/$dir/$f"; my $to = "$out/$dir/$f"; my $as = 'published';
      if ((!-T $p && $f !~ /\.(?:f90|f|h|inc|sh|txt|html)$/i) || -s $p > 10_000_000) { push @left, $f; $nleft++; next; }
      if ($corrected{"$dir/$f"}) {
        my $started = `git -C "$fixes" rev-parse $base:$dir/$f`; my $ours = `git -C "$fixes" hash-object "$p"`;
        die "$dir/$f is not the file the corrections started from\n" unless $started eq $ours;
        open my $w, '>', $to or die; binmode $w; print $w `git -C "$fixes" show $fixed:$dir/$f`; close $w; $as = 'corrected'; $nfixed++;
      } else { copy($p, $to) or die "copy $p: $!"; }
      print $m join("\t", "$dir/$f", -s $to, Digest::SHA->new(256)->add(read_bytes($to))->hexdigest, $as), "\n"; $nfiles++; }
  }
  my $i = $info{$dir};
  print $s join("\t", $dir, $verdict{$dir}, $i->{files}, $i->{routines}, $i->{blocks}, $i->{page}, join(' ', @left)), "\n";
}
close $m; close $s;
open my $c, '>', "$out/SOURCE" or die; binmode $c;
print $c "archive\thttps://github.com/Beliavsky/Burkardt-Fortran-90-codes\t$commit\n";
print $c "corrections\thttps://github.com/Beliavsky/Burkardt-Fortran-90-codes-changes\t$fixed\tfrom $base\n" if $fixes;
close $c;
unlink "$out/CORRECTED.txt";
open my $k, '>', "$out/CORRECTED.tsv" or die; binmode $k; print $k "path\tcommits of the corrections\n";
print $k "$_\t$corrected{$_}\n" for sort keys %corrected; close $k;
printf "%d directories of %d kept, %d files copied, %d of them corrected, %d left out\n", scalar(@kept), scalar(@dirs), $nfiles, $nfixed, $nleft;
