<?php

session_start();
error_reporting(0);
include_once("../core/page_route.php");
include_once("../core/no_cache.php");


if(isset($_POST['sessname']) && isset($_POST['comment']) && isset($_SESSION["mikhmon"])){

    $m_user = explode("?",$_POST['sessname'])[1];
    $comment = $_POST['comment'];

    include_once('../core/routeros_api.class.php');
    include_once("../config/config.php");

    $iphost = explode('!', $data[$m_user][1])[1];
    $userhost = explode('@|@', $data[$m_user][2])[1];
    $passwdhost = explode('#|#', $data[$m_user][3])[1];

    $API = new RouterosAPI();
    $API->debug = false;

    if($API->connect($iphost, $userhost, dec_rypt($passwdhost))){

        // Guard: hanya hapus user yang belum pernah login (uptime=00:00:00)
        $getuser = $API->comm("/ip/hotspot/user/print", array(
            "?comment" => $comment,
            "?uptime"  => "00:00:00",
        ));

        $deleted = 0;
        $total = count($getuser);
        for ($i = 0; $i < $total; $i++) {
            $uid = $getuser[$i]['.id'];
            if (!empty($uid)) {
                $API->comm("/ip/hotspot/user/remove", array(
                    ".id" => $uid,
                ));
                $deleted++;
            }
        }

        $mess = array(
            "message" => "success",
            "deleted" => $deleted,
        );
        echo json_encode($mess);
    }else{
        $mess = array(
            "message" => "error",
        );
        echo json_encode($mess);
    }

}else{
    $get_self = explode("/",$_SERVER['PHP_SELF']);
    $self[] = $get_self[count($get_self)-1];

    if($self[0] !== "index.php"  && $self[0] !==""){
        include_once("../core/page_route.php");
        include_once("../core/route.php");
    }
}

?>
