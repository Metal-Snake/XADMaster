/*
 * XADZipShrinkHandle.h
 *
 * Copyright (c) 2017-present, MacPaw Inc. All rights reserved.
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
 * MA 02110-1301  USA
 */
#import "CSByteStreamHandle.h"

#define ShrinkTableSize 8192

@interface XADZipShrinkHandle:CSByteStreamHandle
{
	// [Xee] An own table instead of LZW.h: clearing it only removes the leaves of the tree, so
	// that codes in use and free ones are mixed.
	int16_t parents[ShrinkTableSize]; // or one of the constants in the implementation
	uint8_t lastbytes[ShrinkTableSize];
	int symbolsize,prevsymbol,nextfree;

	int currbyte;
	uint8_t buffer[ShrinkTableSize];
}

-(id)initWithHandle:(CSHandle *)handle length:(off_t)length;

-(void)resetByteStream;
-(void)clearLeaves;
-(int)outputSymbol:(int)symbol;
-(uint8_t)produceByteAtOffset:(off_t)pos;

@end
