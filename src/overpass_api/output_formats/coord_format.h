/** Copyright 2008, 2009, 2010, 2011, 2012, 2013, 2014, 2015, 2016, 2017, 2018 Roland Olbricht et al.
 *
 * This file is part of Overpass_API.
 *
 * Overpass_API is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Affero General Public License as
 * published by the Free Software Foundation, either version 3 of the
 * License, or (at your option) any later version.
 *
 * Overpass_API is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU Affero General Public License
 * along with Overpass_API.  If not, see <http://www.gnu.org/licenses/>.
 */

#ifndef DE__OSM3S___OVERPASS_API__OUTPUT_FORMATS__COORD_FORMAT_H
#define DE__OSM3S___OVERPASS_API__OUTPUT_FORMATS__COORD_FORMAT_H


#include <cmath>
#include <cstring>
#include <iomanip>
#include <ostream>


/* Fast replacement for  out<<std::fixed<<std::setprecision(7)<<value  for coordinates.
 *
 * The output is byte-identical to the stream (i.e. printf "%.7f") formatting:
 * For |value| < 1000, value*1e7 is computed with an absolute error below 1e-6. If the
 * product is not close to a rounding tie, the correctly rounded result is the nearest
 * integer, which is then printed digit by digit. All other values (near ties, NaN, inf,
 * large values) are formatted by the stream itself. The stream is left in the same state
 * (fixed, precision 7) as with the manipulators.
 */
struct Fixed7
{
  explicit Fixed7(double value_) : value(value_) {}
  double value;
};


// Writes the formatted value to buf (at least 16 chars) and returns its length,
// or returns 0 if the value is not covered by the fast path.
inline unsigned int format_fixed7(double value, char* buf)
{
  if (std::isfinite(value) && std::fabs(value) < 1000.)
  {
    double scaled = value * 10000000.;
    double rounded = std::nearbyint(scaled);
    if (std::fabs(scaled - rounded) < 0.4999)
    {
      static const char digit_pairs[] =
          "00010203040506070809101112131415161718192021222324252627282930313233343536373839"
          "40414243444546474849505152535455565758596061626364656667686970717273747576777879"
          "8081828384858687888990919293949596979899";

      char* out = buf;
      if (std::signbit(value))
        *out++ = '-';
      unsigned long n = (unsigned long)std::fabs(rounded);
      unsigned long int_part = n / 10000000;
      unsigned long frac_part = n % 10000000;

      if (int_part >= 100)
      {
        *out++ = '0' + int_part / 100;
        memcpy(out, &digit_pairs[2 * (int_part % 100)], 2);
        out += 2;
      }
      else if (int_part >= 10)
      {
        memcpy(out, &digit_pairs[2 * int_part], 2);
        out += 2;
      }
      else
        *out++ = '0' + int_part;

      *out++ = '.';
      memcpy(out, &digit_pairs[2 * (frac_part / 100000)], 2);
      memcpy(out + 2, &digit_pairs[2 * (frac_part / 1000 % 100)], 2);
      memcpy(out + 4, &digit_pairs[2 * (frac_part / 10 % 100)], 2);
      out[6] = '0' + frac_part % 10;
      out += 7;
      return out - buf;
    }
  }
  return 0;
}


inline std::ostream& operator<<(std::ostream& out, const Fixed7& rhs)
{
  out<<std::fixed<<std::setprecision(7);
  char buf[16];
  unsigned int len = format_fixed7(rhs.value, buf);
  if (len)
    out.write(buf, len);
  else
    out<<rhs.value;
  return out;
}


#endif
