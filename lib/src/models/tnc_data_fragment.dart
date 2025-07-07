import 'dart:typed_data';

import 'package:radio/src/internal/bit_buffer.dart';

class TncDataFragment {
  final bool isFinalFragment;
  final bool withChannelId;
  final int fragmentId; // 6-bit value
  final Uint8List data;
  final int? channelId;

  TncDataFragment({
    required this.isFinalFragment,
    required this.withChannelId,
    required this.fragmentId,
    required this.data,
    this.channelId,
  });

  static List<TncDataFragment> tncFragments = [];

  factory TncDataFragment.fromBytes(Uint8List bytes) {
    final reader = BitBufferReader(bytes);
    final isFinalFragment = reader.readBool();
    final withChannelId = reader.readBool();
    final fragmentId = reader.readBits(6);

    final remainingBits = (bytes.length * 8) - 8;
    final dataBits = withChannelId ? (remainingBits - 8) : remainingBits;
    final data = reader.readByteArray(dataBits ~/ 8);

    final channelId = withChannelId ? reader.readBits(8) : null;

    return TncDataFragment(
      isFinalFragment: isFinalFragment,
      withChannelId: withChannelId,
      fragmentId: fragmentId,
      data: data,
      channelId: channelId,
    );
  }

  Uint8List toBytes() {
    final writer = BitBufferWriter();
    writer.writeBool(isFinalFragment);
    writer.writeBool(withChannelId);
    writer.writeBits(fragmentId, 6);
    writer.writeByteArray(data);
    if (withChannelId && channelId != null) {
      writer.writeBits(channelId!, 8);
    }
    return writer.toBytes();
  }

  static List<Uint8List> fragmentTncData({
    required Uint8List ax25Packet,
    required bool withChannelId,
    int maxDataLength = 35,
    int? channelId,
  }) {
    final fragments = <Uint8List>[];
    final totalLength = ax25Packet.length;
    final fragmentCount = (totalLength / maxDataLength).ceil();

    for (int i = 0; i < fragmentCount; i++) {
      final start = i * maxDataLength;
      final end = (i + 1) * maxDataLength;
      final isFinal = (i == fragmentCount - 1);

      final slice = ax25Packet.sublist(
        start,
        end > totalLength ? totalLength : end,
      );

      final fragment = TncDataFragment(
        isFinalFragment: isFinal,
        withChannelId: withChannelId,
        fragmentId: i,
        data: slice,
        channelId: withChannelId ? channelId : null,
      );

      fragments.add(fragment.toBytes());
    }

    return fragments;
  }

  // Merge fragments into a single TncDataFragment
  static TncDataFragment? mergeFragments(TncDataFragment finalFragment) {
    if (!finalFragment.isFinalFragment) {
      throw ArgumentError('mergeFragments requires a final fragment');
    }

    // Collect all fragments, including the final one
    final allFragments = [...tncFragments, finalFragment];

    // Validate fragments
    if (allFragments.isEmpty) {
      return finalFragment; // Single fragment case
    }

    // Check for consistent withChannelId and channelId
    final withChannelId = allFragments.first.withChannelId;
    final channelId = allFragments.first.channelId;
    if (allFragments.any(
      (f) => f.withChannelId != withChannelId || f.channelId != channelId,
    )) {
      throw StateError(
        'Inconsistent withChannelId or channelId across fragments',
      );
    }

    // Sort by fragmentId
    allFragments.sort((a, b) => a.fragmentId.compareTo(b.fragmentId));

    // Check for missing or duplicate fragments
    final expectedIds = List.generate(
      allFragments.last.fragmentId + 1,
      (i) => i,
    );
    final actualIds = allFragments.map((f) => f.fragmentId).toList();
    if (actualIds.length != expectedIds.length ||
        !actualIds.every(expectedIds.contains)) {
      throw StateError(
        'Missing or duplicate fragments: expected $expectedIds, got $actualIds',
      );
    }

    // Merge data
    final totalLength = allFragments.fold<int>(
      0,
      (sum, f) => sum + f.data.length,
    );
    final mergedData = Uint8List(totalLength);
    int offset = 0;
    for (final fragment in allFragments) {
      mergedData.setRange(offset, offset + fragment.data.length, fragment.data);
      offset += fragment.data.length;
    }

    // Create merged fragment
    final mergedFragment = TncDataFragment(
      isFinalFragment: true,
      withChannelId: withChannelId,
      fragmentId: 0, // Reset to 0 for merged fragment
      data: mergedData,
      channelId: channelId,
    );

    // Clear fragments
    tncFragments.clear();

    return mergedFragment;
  }

  // Handle incoming fragment
  static TncDataFragment handleFragment(TncDataFragment fragment) {
    if (fragment.isFinalFragment) {
      final merged = mergeFragments(fragment);
      return merged ?? fragment;
    } else {
      // Avoid duplicates
      tncFragments.removeWhere((f) => f.fragmentId == fragment.fragmentId);
      tncFragments.add(fragment);
      return fragment; // Return fragment as-is until final arrives
    }
  }

  Map<String, dynamic> toMap() => {
    'isFinalFragment': isFinalFragment,
    'withChannelId': withChannelId,
    'fragmentId': fragmentId,
    'data': data,
    'channelId': channelId,
  };
}
