import 'package:kazumi/utils/ko_labels.dart';
import 'package:kazumi/korean/ko.dart';
import 'package:flutter/material.dart';
import 'package:kazumi/bean/dialog/adaptive_bottom_sheet.dart';
import 'package:kazumi/bean/widget/bangumi_avatar.dart';
import 'package:kazumi/modules/characters/character_item.dart';
import 'package:kazumi/pages/info/character_page.dart';

class CharacterCard extends StatelessWidget {
  const CharacterCard({
    super.key,
    required this.characterItem,
  });

  final CharacterItem characterItem;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: BangumiAvatar(
        imageUrl: characterItem.avator.grid,
      ),
      title: KoLabel(characterItem.name,(v)=>Text(
        v,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),japanese:true),
      subtitle: characterItem.actorList.isNotEmpty
          ? KoLabel(characterItem.actorList[0].name,(v)=>Text(v),japanese:true)
          : null,
      trailing: Text(koLabel(characterItem.relation)),
      onTap: () {
        showAdaptiveBottomSheet<void>(
          context: context,
          builder: (context) {
            return CharacterPage(
              characterID: characterItem.id,
              characterName: characterItem.name,
              characterRelation: characterItem.relation,
              actorNames: characterItem.actorList
                  .map((actor) => actor.name.trim())
                  .where((name) => name.isNotEmpty)
                  .toSet()
                  .toList(),
            );
          },
        );
      },
    );
  }
}
