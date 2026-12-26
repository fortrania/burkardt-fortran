# burkardt-fortran

An unofficial, unchanged copy of a part of John Burkardt's Fortran 90 codes:
the part whose files all say they are under the MIT license. It is kept as
a fixed set of real programs to translate, build and run. Nothing here is
this organization's own work but the few files named under *What was added*.

This copy is not made, reviewed or endorsed by the author of the codes or by
the maintainer of the archive it is taken from.

## Where it is from

- **The codes** are John Burkardt's, published at
  <https://people.sc.fsu.edu/~jburkardt/f_src/f_src.html>.
- **The copy is taken from an archive of that site**,
  <https://github.com/Beliavsky/Burkardt-Fortran-90-codes>, at the commit
  the file `SOURCE` names. The site may have changed since.
- **Every file is as it is there, byte for byte.** `MANIFEST.tsv` has each
  file's size and SHA-256, to check it by.

## What is kept

662 of the archive's 1,697 directories, 2,638 files: 264 test programs with
the libraries they use, and libraries with no test here. Of the test
programs, 254 build with gfortran from this copy alone; the other 10 want
something that is not here (LAPACK, FFTW, DISLIN, OpenMP) or hold several
programs in one directory.

A directory is kept only where all of this holds for it and for every
library it links:

- every licence block in its Fortran files says "This code is distributed
  under the MIT license";
- every routine has such a block;
- every author block names John Burkardt and nothing else: not another
  author, and not "version by John Burkardt", which says there was an
  original;
- the word "copyright" does not appear;
- its page, `NAME/NAME.html`, says the code and data files on it are under
  the MIT license;
- it is not an algorithm of a journal by its name, `tomsNNN` or `asaNNN`;
- it is not a collection of other people's writing: `quotes`, whose code is
  his and whose texts are not his to license, is left out by name.

`SELECTION.tsv` lists every directory of the archive with the verdict it
got, so that what is not here, and why, can be read too. The rule is
stricter than the license asks: a code that is his version of another
author's work, a library such as LINPACK among them, is left out even where
its files say MIT.

The rule reads what the files say and no more. A routine adapted from a
paper or a book may name him alone, and the reference it gives is then the
only sign of where it came from.

Pictures are left out, and listed in `SELECTION.tsv` beside their directory.

## Known faults in the codes

The codes are kept as published, faults included. Corrections found by
running the test programs with run-time checks are collected, one commit
each, at <https://github.com/Beliavsky/Burkardt-Fortran-90-codes-changes>.
None of them is applied at the tag `as-published`.

## How a program is built

Each directory `NAME` holds one library, `NAME.f90`, and `NAME_test` its
test program, `NAME_test.f90`, with the output the author's run gave,
`NAME_test.txt`. The script `NAME_test.sh` names the libraries the test
links, as `/$HOME/lib/LIBRARY.o` or `-lLIBRARY`; each is the directory
`LIBRARY` here. A test with no script links the library of its own name.

## What was added

- `README.md`, `LICENSE`, `.gitattributes`.
- `tools/select.pl`, which made this copy from a checkout of the archive
  and makes it again: `perl tools/select.pl <archive> . <commit>`.
- `MANIFEST.tsv`, `SELECTION.tsv`, `SOURCE` and `CORRECTED.tsv`, which the
  script wrote.

## A faithful copy, with no warranty

- **Everything here but the files named under *What was added* is a copy of
  what the sources above published**: each file byte for byte as it was
  there. Nothing else was changed,
  added to a file or taken from one.
- **It is provided as it is, without warranty of any kind**, as the license
  says. Those who keep this copy wrote none of the codes, have not checked
  them for fitness for any purpose, and accept no liability for them or for
  any use of them.
- **Whose work it is**: the codes are their author's, and the corrections
  their maintainer's. A holder of rights in anything here who wants it
  taken out, and a reader who finds something that should not be here, may
  say so in an issue of this repository.

## License

MIT, as each file of the codes says; see `LICENSE`. The copyright in each
code is its author's. The added files are under the same license.
