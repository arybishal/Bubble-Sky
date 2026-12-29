# Tuning report 4.4-levels-101-150

Generate -> validate -> booster-free bot -> 4.2 shot/star recommendation -> verification replay. Bot-playtest only; human playtest pending.

| Level | Goal | Wave | Pattern | Seed | Attempts | Bot | Tuned shots | Stars | Verify | Flag | Validator |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 101 | clear | easy | blocks | 1101 | 1 | 16/27 | 29 | [1050, 1650, 2100] | WON 16/29 score 2352 | fair | 0 err / 1 warn |
| 102 | clear | medium | blocks | 105831 | 2 | 13/25 | 21 | [800, 1250, 1600] | WON 13/21 score 1755 | fair | 0 err / 0 warn |

Level 102 rejected attempts: #1 seed 1102 bot_fail_shots_out
| 103 | rescue | medium | clusters | 1103 | 1 | 5/23 | 8 | [450, 700, 900] | WON 5/8 score 977 | fair | 0 err / 0 warn |
| 104 | clear | medium | rings | 1104 | 1 | 11/28 | 18 | [700, 1050, 1400] | WON 11/18 score 1535 | fair | 0 err / 0 warn |
| 105 | balloons | hard | blocks | 1105 | 1 | 10/19 | 15 | [550, 800, 1050] | WON 10/15 score 1173 | fair | 0 err / 0 warn |
| 106 | clear | medium | rings | 1106 | 1 | 17/28 | 28 | [900, 1400, 1800] | WON 17/28 score 1982 | fair | 0 err / 0 warn |
| 107 | rescue | medium | blocks | 105836 | 2 | 5/20 | 8 | [250, 400, 500] | WON 5/8 score 565 | fair | 0 err / 0 warn |

Level 107 rejected attempts: #1 seed 1107 trivial_1_shots
| 108 | clear | medium | diagonal | 1108 | 1 | 10/28 | 16 | [700, 1050, 1350] | WON 10/16 score 1508 | fair | 0 err / 0 warn |
| 109 | balloons | hard | columns | 1109 | 1 | 10/19 | 15 | [550, 900, 1150] | WON 10/15 score 1251 | fair | 0 err / 0 warn |
| 110 | boss | boss | blocks | 105839 | 2 | 17/30 | 23 | [850, 1300, 1650] | WON 17/23 score 1836 | fair | 0 err / 0 warn |

Level 110 rejected attempts: #1 seed 1110 too_hard_24_of_35
| 111 | clear | easy | diagonal | 1111 | 1 | 6/27 | 11 | [550, 800, 1050] | WON 6/11 score 1174 | fair | 0 err / 0 warn |
| 112 | clear | medium | clusters | 105841 | 2 | 8/25 | 13 | [650, 1000, 1300] | WON 8/13 score 1440 | fair | 0 err / 1 warn |

Level 112 rejected attempts: #1 seed 1112 too_hard_22_of_28
| 113 | rescue | medium | stripes | 1113 | 1 | 4/20 | 7 | [350, 550, 700] | WON 4/7 score 774 | fair | 0 err / 0 warn |
| 114 | clear | medium | diagonal | 1114 | 1 | 10/28 | 16 | [650, 1050, 1350] | WON 10/16 score 1490 | fair | 0 err / 0 warn |
| 115 | balloons | hard | rings | 1115 | 1 | 8/19 | 12 | [350, 550, 700] | WON 8/12 score 759 | fair | 0 err / 0 warn |
| 116 | clear | medium | columns | 1116 | 1 | 7/27 | 12 | [600, 950, 1250] | WON 7/12 score 1381 | fair | 0 err / 0 warn |
| 117 | rescue | medium | clusters | 105846 | 2 | 6/20 | 10 | [250, 400, 550] | WON 6/10 score 596 | fair | 0 err / 0 warn |

Level 117 rejected attempts: #1 seed 1117 trivial_3_shots
| 118 | clear | medium | diagonal | 1118 | 1 | 8/28 | 13 | [650, 1050, 1300] | WON 8/13 score 1466 | fair | 0 err / 0 warn |
| 119 | balloons | hard | rings | 1119 | 1 | 7/23 | 11 | [600, 900, 1150] | WON 7/11 score 1279 | fair | 0 err / 0 warn |
| 120 | boss | boss | rings | 105849 | 2 | 20/35 | 27 | [800, 1200, 1550] | WON 20/27 score 1748 | fair | 0 err / 0 warn |

Level 120 rejected attempts: #1 seed 1120 too_hard_32_of_36
| 121 | clear | easy | clusters | 1121 | 1 | 5/27 | 9 | [550, 850, 1100] | WON 5/9 score 1221 | fair | 0 err / 1 warn |
| 122 | clear | medium | diagonal | 1122 | 1 | 11/25 | 18 | [700, 1100, 1400] | WON 11/18 score 1582 | fair | 0 err / 0 warn |
| 123 | rescue | medium | columns | 1123 | 1 | 7/23 | 12 | [600, 950, 1200] | WON 7/12 score 1361 | fair | 0 err / 0 warn |
| 124 | clear | medium | columns | 105853 | 2 | 11/25 | 18 | [650, 1050, 1350] | WON 11/18 score 1481 | fair | 0 err / 0 warn |

Level 124 rejected attempts: #1 seed 1124 too_hard_21_of_28
| 125 | balloons | hard | columns | 1125 | 1 | 5/23 | 8 | [500, 750, 1000] | WON 5/8 score 1093 | fair | 0 err / 0 warn |
| 126 | clear | medium | diagonal | 1126 | 1 | 11/28 | 18 | [750, 1200, 1550] | WON 11/18 score 1712 | fair | 0 err / 0 warn |
| 127 | rescue | medium | columns | 1127 | 1 | 9/23 | 15 | [650, 1000, 1250] | WON 9/15 score 1412 | fair | 0 err / 0 warn |
| 128 | clear | medium | rings | 105857 | 2 | 16/28 | 26 | [900, 1350, 1750] | WON 16/26 score 1946 | fair | 0 err / 0 warn |

Level 128 rejected attempts: #1 seed 1128 too_hard_22_of_28
| 129 | balloons | hard | stripes | 1129 | 1 | 6/19 | 9 | [300, 450, 550] | WON 6/9 score 638 | fair | 0 err / 0 warn |
| 130 | boss | boss | columns | 105859 | 2 | 23/36 | 32 | [900, 1400, 1800] | WON 23/32 score 1994 | fair | 0 err / 0 warn |

Level 130 rejected attempts: #1 seed 1130 too_hard_25_of_35
| 131 | clear | easy | clusters | 1131 | 1 | 13/27 | 24 | [850, 1300, 1700] | WON 13/24 score 1882 | fair | 0 err / 0 warn |
| 132 | clear | medium | stripes | 1132 | 1 | 5/26 | 8 | [500, 800, 1000] | WON 5/8 score 1130 | fair | 0 err / 1 warn |
| 133 | rescue | medium | rings | 105862 | 2 | 9/23 | 15 | [450, 700, 900] | WON 9/15 score 1015 | fair | 0 err / 0 warn |

Level 133 rejected attempts: #1 seed 1133 trivial_2_shots
| 134 | clear | medium | columns | 1134 | 1 | 12/27 | 20 | [750, 1150, 1500] | WON 12/20 score 1639 | fair | 0 err / 0 warn |
| 135 | balloons | hard | clusters | 1135 | 1 | 14/23 | 21 | [750, 1200, 1500] | WON 14/21 score 1690 | fair | 0 err / 0 warn |
| 136 | clear | medium | rings | 1136 | 1 | 14/28 | 23 | [850, 1300, 1650] | WON 14/23 score 1846 | fair | 0 err / 0 warn |
| 137 | rescue | medium | diagonal | 1137 | 1 | 11/23 | 18 | [650, 1050, 1350] | WON 11/18 score 1491 | fair | 0 err / 0 warn |
| 138 | clear | medium | columns | 105867 | 2 | 5/28 | 8 | [550, 900, 1150] | WON 5/8 score 1258 | fair | 0 err / 2 warn |

Level 138 rejected attempts: #1 seed 1138 too_hard_18_of_27
| 139 | balloons | hard | columns | 1139 | 1 | 6/19 | 9 | [350, 550, 700] | WON 6/9 score 784 | fair | 0 err / 0 warn |
| 140 | boss | boss | diagonal | 1140 | 1 | 18/36 | 25 | [800, 1200, 1550] | WON 18/25 score 1736 | fair | 0 err / 0 warn |
| 141 | clear | easy | columns | 105870 | 2 | 10/27 | 18 | [700, 1050, 1350] | WON 10/18 score 1502 | fair | 0 err / 0 warn |

Level 141 rejected attempts: #1 seed 1141 too_hard_18_of_27
| 142 | clear | medium | stripes | 1142 | 1 | 6/28 | 10 | [650, 1050, 1350] | WON 6/10 score 1482 | fair | 0 err / 1 warn |
| 143 | rescue | medium | blocks | 1143 | 1 | 8/22 | 13 | [500, 750, 950] | WON 8/13 score 1067 | fair | 0 err / 0 warn |
| 144 | clear | medium | stripes | 105873 | 2 | 8/28 | 13 | [700, 1100, 1400] | WON 8/13 score 1578 | fair | 0 err / 1 warn |

Level 144 rejected attempts: #1 seed 1144 trivial_4_shots
| 145 | balloons | hard | diagonal | 1145 | 1 | 7/22 | 11 | [600, 950, 1200] | WON 7/11 score 1338 | fair | 0 err / 0 warn |
| 146 | clear | medium | clusters | 1146 | 1 | 11/28 | 18 | [750, 1150, 1500] | WON 11/18 score 1670 | fair | 0 err / 0 warn |
| 147 | rescue | medium | columns | 1147 | 1 | 7/23 | 12 | [700, 1050, 1400] | WON 7/12 score 1532 | fair | 0 err / 1 warn |
| 148 | clear | medium | stripes | 1148 | 1 | 15/25 | 24 | [750, 1200, 1550] | WON 15/24 score 1703 | fair | 0 err / 0 warn |
| 149 | balloons | hard | rings | 1149 | 1 | 9/22 | 14 | [600, 900, 1150] | WON 9/14 score 1289 | fair | 0 err / 0 warn |
| 150 | boss | boss | diagonal | 105879 | 2 | 17/36 | 23 | [700, 1100, 1400] | WON 17/23 score 1578 | fair | 0 err / 0 warn |

Level 150 rejected attempts: #1 seed 1150 too_hard_26_of_35
